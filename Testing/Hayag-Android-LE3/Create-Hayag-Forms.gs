// Hayag LE3 (v1.1.1, code 4) | Run createHayagForms in a new, private Apps Script project.
// Creates unpublished drafts. No sharing, email or external services.
function createHayagForms() {
  const lock = LockService.getUserLock();
  lock.waitLock(10000);
  try {
    const saved = PropertiesService.getUserProperties();
    for (const spec of hayagForms_) {
      const key = 'Hayag-v1.1.1-' + spec.code;
      const previous = saved.getProperty(key);
      if (previous) {
        console.log(spec.title + ' (existing draft, check for completeness): ' + previous);
        continue;
      }
      const form = FormApp.create(spec.title, false);
      const url = form.getEditUrl();
      saved.setProperty(key, url);
      console.log(spec.title + ' — edit: ' + url);
      form.setCollectEmail(false).setProgressBar(true).setShuffleQuestions(false);
      form.setDescription(spec.description);
      form.setConfirmationMessage('Thank you for helping the Hayag team improve the Android app.');
      let count = 0;
      for (const row of spec.rows) {
        if (row.section) {
          const heading = count === 0 ? form.addSectionHeaderItem() : form.addPageBreakItem();
          heading.setTitle(row.section);
          continue;
        }
        let item;
        switch (row.type) {
          case 'Short answer': item = form.addTextItem(); break;
          case 'Paragraph': item = form.addParagraphTextItem(); break;
          case 'Date': item = form.addDateItem().setIncludesYear(true); break;
          case 'Multiple choice':
            item = form.addMultipleChoiceItem().setChoiceValues(row.options || spec.scale);
            break;
          default: throw new Error('Unknown question type at ' + row.title);
        }
        item.setTitle(row.title).setRequired(row.required);
        if (row.help) item.setHelpText(row.help);
        count++;
      }
      if (count !== spec.count || form.getItems().length !== spec.rows.length) {
        throw new Error('Check the draft for incomplete items.');
      }
      console.log('Completed ' + count + ' questions for ISO/IEC ' + spec.code);
    }
  } finally {
    lock.releaseLock();
  }
}

const hayagForms_ = [
  {
    "code": "25010",
    "count": 43,
    "title": "Hayag | ISO/IEC 25010 Product Quality Evaluation Form",
    "description": "Use Hayag for Android v1.1.1 (version code 4) on an Android 8.0 or newer phone or tablet with internet access. Sign in with Google using your test account, then explore both preloaded sample organizations: Student Council (Officer) and Arts Society (Member).\n\nIn Student Council (Officer), check the Overview balance, open the Ledger tab to inspect a pending receipt and verify or reject an expense, try adding a transaction, check the Budget categories, and try marking a fine as paid in the Fines tab. Switch to Arts Society (Member) to confirm officer actions are hidden. Use Reset demo data in the menu or organization list if needed, and Sign out when finished.\n\nAcademic demo disclosure: Google Sign-In and session management are real, while organization financial records (transactions, receipts, budgets, fines, and history) are simulated sample data stored locally on your device for academic evaluation. Rate only what you observed, and choose N/A for items you could not observe.\n\nResponses are for confidential class evaluation. Use an alias or skip the name field. Leave out emails, passwords, codes, private account details and real financial information.",
    "scale": [
      "5 — Excellent",
      "4 — Very Good",
      "3 — Good",
      "2 — Needs Improvement",
      "1 — Fail",
      "N/A — Not observed or not applicable"
    ],
    "rows": [
      { "section": "Section 1: Evaluation Record" },
      { "title": "Q01 — App name (Hayag for Android)", "type": "Short answer", "required": true },
      { "title": "Q02 — Version tested (expected 1.1.1, code 4)", "type": "Short answer", "required": true },
      { "title": "Q03 — Date you tested Hayag", "type": "Date", "required": true },
      { "title": "Q04 — Test conditions", "type": "Paragraph", "required": true, "help": "Device model, Android version, connection type and organizations/roles tested." },
      { "section": "Section 2: Respondent Profile" },
      { "title": "Q05 — Name or alias", "type": "Short answer", "required": false },
      { "title": "Q06 — Technical tester group", "type": "Multiple choice", "required": true, "options": ["Student developer", "Instructor", "QA tester", "Technical staff", "Other"] },
      { "title": "Q07 — Assigned role or test scenario", "type": "Short answer", "required": true },
      { "title": "Q08 — Experience testing similar Android apps", "type": "Multiple choice", "required": true, "options": ["None", "Limited", "Moderate", "Extensive"] },
      { "section": "Section 3: Functional Suitability" },
      { "title": "Q09 — How well did Hayag support Google Sign-In and entering the organization workspace?", "type": "Multiple choice", "required": true },
      { "title": "Q10 — How accurately did the Overview, Ledger, Budget, and Fines tabs recalculate totals after verifying, adding, or cancelling entries?", "type": "Multiple choice", "required": true },
      { "title": "Q11 — How accurately did Hayag enforce role differences between Student Council (Officer) and Arts Society (Member)?", "type": "Multiple choice", "required": true },
      { "section": "Section 4: Performance Efficiency" },
      { "title": "Q12 — How quickly did the organization list and Overview dashboard load after sign-in?", "type": "Multiple choice", "required": true },
      { "title": "Q13 — How efficient was memory use during sign-in and workspace navigation, based on available measurements?", "type": "Multiple choice", "required": true },
      { "title": "Q14 — How responsive was switching tabs and scrolling through transactions, budgets, and fines?", "type": "Multiple choice", "required": true },
      { "section": "Section 5: Compatibility" },
      { "title": "Q15 — How reliably did the Google account chooser return control to Hayag?", "type": "Multiple choice", "required": true },
      { "title": "Q16 — How reliably did Reset demo data restore the original sample balances, transactions, and fines?", "type": "Multiple choice", "required": true },
      { "section": "Section 6: Usability" },
      { "title": "Q17 — How clearly did the welcome screen explain the purpose of signing in?", "type": "Multiple choice", "required": true },
      { "title": "Q18 — How easy was it to learn how to switch organizations and navigate Overview, Ledger, Budget, and Fines?", "type": "Multiple choice", "required": true },
      { "title": "Q19 — How easy was it to find Sign out and Switch organization?", "type": "Multiple choice", "required": true },
      { "title": "Q20 — How helpful was the guidance after an invalid form input or cancelled sign-in attempt?", "type": "Multiple choice", "required": true },
      { "title": "Q21 — How legible were the balances, labels, and status indicators on your screen?", "type": "Multiple choice", "required": true },
      { "title": "Q22 — How usable were the controls with your device display and accessibility settings?", "type": "Multiple choice", "required": true },
      { "section": "Section 7: Reliability" },
      { "title": "Q23 — How consistently did Hayag handle repeated sign-in, tab switching, and verification actions without crashing?", "type": "Multiple choice", "required": true },
      { "title": "Q24 — How reliably did local demo changes persist after closing and reopening the app?", "type": "Multiple choice", "required": true },
      { "title": "Q25 — How well did Hayag preserve your current screen when you rotated the device?", "type": "Multiple choice", "required": true },
      { "title": "Q26 — How cleanly did the app handle temporary loss of internet connectivity during sign-in or session restore?", "type": "Multiple choice", "required": true },
      { "section": "Section 8: Security" },
      { "title": "Q27 — How reliably did Hayag hide organization data after sign-out?", "type": "Multiple choice", "required": true },
      { "title": "Q28 — How consistently did Hayag enforce the two-officer rule (blocking self-verification of entries you added)?", "type": "Multiple choice", "required": true },
      { "title": "Q29 — How well did error messages keep private account details out of view?", "type": "Multiple choice", "required": true },
      { "title": "Q30 — How reliably did reopening Hayag after sign-out keep the previous session closed?", "type": "Multiple choice", "required": true },
      { "title": "Q31 — How consistently were officer-only actions (Add transaction, Verify/Reject, Add fine) hidden in the Member view?", "type": "Multiple choice", "required": true },
      { "section": "Section 9: Maintainability" },
      { "title": "Q32 — How independently can the UI screens be modified without changing the demo or API data layer?", "type": "Multiple choice", "required": true },
      { "title": "Q33 — How reusable are the shared controls across Hayag screens?", "type": "Multiple choice", "required": true },
      { "title": "Q34 — How easily can a failed sign-in be traced to a specific stage using available diagnostics?", "type": "Multiple choice", "required": true },
      { "title": "Q35 — How easily can sample data or live API integration be updated in the current code?", "type": "Multiple choice", "required": true },
      { "title": "Q36 — How well do automated unit tests cover financial calculations, verification rules, and account flows?", "type": "Multiple choice", "required": true },
      { "section": "Section 10: Portability" },
      { "title": "Q37 — How well did the screen layout (including top header and bottom navigation spacing) fit your Android device?", "type": "Multiple choice", "required": true },
      { "title": "Q38 — How smoothly did Hayag install through Google Play Internal Testing?", "type": "Multiple choice", "required": true },
      { "title": "Q39 — How well did the updated build (v1.1.1) work after an in-place upgrade from an earlier build?", "type": "Multiple choice", "required": true },
      { "section": "Section 11: Comments and Summary" },
      { "title": "Q40 — Which part of Hayag worked best?", "type": "Paragraph", "required": false },
      { "title": "Q41 — Which change would most improve this build?", "type": "Paragraph", "required": false },
      { "title": "Q42 — What issue did you observe? Include steps, expected result and actual result with private details removed.", "type": "Paragraph", "required": false },
      { "title": "Q43 — What other technical observations would help the team?", "type": "Paragraph", "required": false }
    ]
  },
  {
    "code": "25019",
    "count": 27,
    "title": "Hayag | ISO/IEC 25019 Quality-in-Use Evaluation Form",
    "description": "Use Hayag for Android v1.1.1 (version code 4) on an Android 8.0 or newer phone or tablet with internet access.\n\nTap Sign in with Google using your test account. Choose Student Council (Officer) to view the fund balance, open the review queue in Ledger to inspect a receipt and verify or reject a pending expense, try adding a transaction, view the Budget tab, and check member fines in the Fines tab. Then open the menu to switch to Arts Society (Member) to see the member view, and Sign out when finished.\n\nNote: Financial records shown in this test build are sample college student organization data stored locally on your phone for academic evaluation—no real money is moved. Rate only what you observed, and choose N/A for steps you did not try.\n\nResponses are for confidential class evaluation. Use an alias or skip the name field. Leave out emails, passwords, codes, private account details and real financial information.",
    "scale": [
      "5 — Excellent",
      "4 — Very Good",
      "3 — Good",
      "2 — Needs Improvement",
      "1 — Fail",
      "N/A — Not observed or not applicable"
    ],
    "rows": [
      { "section": "Section 1: Evaluation Record" },
      { "title": "Q01 — App name (Hayag for Android)", "type": "Short answer", "required": true },
      { "title": "Q02 — Version tested (expected 1.1.1, code 4)", "type": "Short answer", "required": true },
      { "title": "Q03 — Date you tested Hayag", "type": "Date", "required": true },
      { "title": "Q04 — What did you try to do in Hayag?", "type": "Paragraph", "required": true, "help": "Mention which screens or tasks you tried (e.g., signing in, verifying an expense, adding a transaction, checking budgets or fines, switching organizations)." },
      { "title": "Q05 — Phone or tablet model and Android version", "type": "Short answer", "required": true },
      { "section": "Section 2: Respondent Profile" },
      { "title": "Q06 — Name or alias", "type": "Short answer", "required": false },
      { "title": "Q07 — Your group", "type": "Multiple choice", "required": true, "options": ["Student member", "Student officer", "Faculty adviser", "Staff", "Other"] },
      { "title": "Q08 — Experience using similar Android apps", "type": "Multiple choice", "required": true, "options": ["None", "Limited", "Moderate", "Extensive"] },
      { "section": "Section 3: Effectiveness" },
      { "title": "Q09 — How well could you complete the Google sign-in step?", "type": "Multiple choice", "required": true },
      { "title": "Q10 — How clearly could you view fund balances, transactions, receipts, budgets, and fines?", "type": "Multiple choice", "required": true },
      { "title": "Q11 — How well could you complete your tasks (such as verifying an expense or switching organizations) without an error blocking you?", "type": "Multiple choice", "required": true },
      { "section": "Section 4: Efficiency" },
      { "title": "Q12 — How reasonable was the wait for screens and totals to update?", "type": "Multiple choice", "required": true },
      { "title": "Q13 — How easy was it to find the next step across Overview, Ledger, Budget, and Fines?", "type": "Multiple choice", "required": true },
      { "title": "Q14 — How smoothly did your phone respond while you used Hayag?", "type": "Multiple choice", "required": true },
      { "section": "Section 5: Satisfaction" },
      { "title": "Q15 — How useful was Hayag for understanding how a student organization's funds are spent?", "type": "Multiple choice", "required": true },
      { "title": "Q16 — How confident were you that the balances and budgets updated accurately after your actions?", "type": "Multiple choice", "required": true },
      { "title": "Q17 — How pleasant and uncluttered was the screen design to use?", "type": "Multiple choice", "required": true },
      { "title": "Q18 — How comfortable would you feel using Hayag again without help?", "type": "Multiple choice", "required": true },
      { "section": "Section 6: Freedom from Risk" },
      { "title": "Q19 — How reliably did the app stay open without crashing during your test?", "type": "Multiple choice", "required": true },
      { "title": "Q20 — How well did Hayag keep organization details out of view after you signed out?", "type": "Multiple choice", "required": true },
      { "title": "Q21 — How easy was it to tell which organization and role (Officer vs. Member) you were viewing?", "type": "Multiple choice", "required": true },
      { "title": "Q22 — How clear was it that the financial records in this build were sample data for testing?", "type": "Multiple choice", "required": true },
      { "section": "Section 7: Comments and Summary" },
      { "title": "Q23 — Which part of Hayag worked best for you?", "type": "Paragraph", "required": false },
      { "title": "Q24 — Where did you get stuck or hesitate?", "type": "Paragraph", "required": false },
      { "title": "Q25 — What one change would make Hayag easier to use?", "type": "Paragraph", "required": false },
      { "title": "Q26 — What went wrong, if anything? Describe what you expected and what happened without sharing private details.", "type": "Paragraph", "required": false },
      { "title": "Q27 — What else would you like the Hayag team to know?", "type": "Paragraph", "required": false }
    ]
  }
];
