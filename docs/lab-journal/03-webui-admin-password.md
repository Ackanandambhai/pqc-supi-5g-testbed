

5G Core Network Setup Using Open5GS and UERANSIM
Part 6: WebUI Login and Administrator Password Troubleshooting
Operating System: Ubuntu 24.04.5 LTS
Open5GS Version: 2.8.0
WebUI Address: http://localhost:9999
Database: MongoDB
Status: WebUI running; administrator password update succeeded.
Step 18: Open the Open5GS WebUI
Open Firefox on the Ubuntu machine and navigate to:
http://localhost:9999
Purpose: Opens the Open5GS WebUI used to manage the 5G Core configuration and subscriber records.
The installer reported the following default administrator credentials:
Username: admin
Password: 1423
Log in using these credentials if the default account is still active.
Expected result: The Open5GS WebUI dashboard opens.
Security note: Change the default administrator password after the initial login.
Step 19: Attempt to change the administrator password
After logging in, navigate to:
Account → Change Password
Enter the required password information and click Save.
Problem encountered: The page became stuck when saving the password. The password change did not complete through the WebUI.
The same problem occurred in both Firefox Private Browsing and a normal Firefox window.
Conclusion: Private Browsing was not the apparent cause of the problem.
Step 20: Check the Open5GS WebUI service logs
Run:
sudo journalctl -u open5gs-webui --since "10 minutes ago" --no-pager -n 60
Purpose: Displays recent logs from the Open5GS WebUI service to help identify application errors.
Observed result: No entries were returned for the requested period.
This did not identify the cause of the password-saving problem.
Step 21: Inspect the browser error
Firefox Developer Tools were opened using:
F12
The Console tab showed this error:
Uncaught DOMException: The operation failed for an operation-specific reason
Purpose: The browser console helps identify JavaScript errors that may affect WebUI operations.
Observed result: The error appeared while investigating the password-saving problem.
However, the exact source of the browser error was not identified. The normal Firefox window also exhibited the issue.
Decision: Instead of repeatedly attempting to save the password through the same form, a direct account-model update was used.
Step 22: Change the administrator password through Node.js
Open a terminal on the Ubuntu machine.
The following command connects to the existing Open5GS MongoDB database, locates the administrator account, updates the password using the Open5GS account model, and saves the change.
Command:
read -rsp "New admin password: " NEWPASS
printf '\n'
read -rsp "Confirm new password: " CONFIRM
printf '\n'

if [ -z "$NEWPASS" ] || [ "$NEWPASS" != "$CONFIRM" ]; then
    echo "Passwords are empty or do not match. No changes made."
else
    cd /usr/lib/node_modules/open5gs &&
    NEW_ADMIN_PASSWORD="$NEWPASS" /usr/bin/node -e '
const mongoose = require("mongoose");
const Account = require("./server/models/account");

(async () => {
  try {
    await mongoose.connect("mongodb://127.0.0.1/open5gs");

    const account = await Account.findOne({ username: "admin" });
    if (!account) throw new Error("Admin account not found");

    await new Promise((resolve, reject) => {
      account.setPassword(process.env.NEW_ADMIN_PASSWORD, err =>
        err ? reject(err) : resolve()
      );
    });

    await account.save();
    console.log("Administrator password updated successfully.");
  } catch (err) {
    console.error("Password update failed:", err.message);
    process.exitCode = 1;
  } finally {
    await mongoose.disconnect().catch(() => {});
  }
})();
'
fi

unset NEWPASS CONFIRM
How the command works:
Prompts for the new password without displaying it in the terminal.
Requests confirmation of the new password.
Checks that both entries match and are not empty.
Connects to the existing open5gs database.
Finds the account with username admin.
Calls the account model's setPassword() method.
Saves the updated account.
Closes the database connection and clears the temporary shell variables.
Expected successful output:
Administrator password updated successfully.
Important: Use the command exactly as shown. Enter your chosen password only at the hidden prompts, not inside the command itself.
This procedure changes the administrator password without deleting the subscriber collection or recreating the Open5GS database.
Step 23: Verify administrator login
After the command completes successfully:
Open the WebUI:
http://localhost:9999
Log out if you are still logged in.
Sign in using:
Username: admin
Password: Your newly configured password
Confirm that the dashboard opens.
Expected result: The administrator can log in using the new password.
Do not use the original default password after changing it. Also, do not record the new password in shared documentation.
Step 24: Verify the WebUI service status
Run:
sudo systemctl status open5gs-webui --no-pager
The previously observed service status was:
open5gs-webui.service - Open5GS WebUI
Active: active (running)
The service startup log also reported:
Ready on http://localhost:9999
Purpose: Confirms that the WebUI process is running independently of the password-change troubleshooting.
The password update does not require reinstalling Open5GS or restarting the WebUI service.

Part 7: Troubleshooting Summary
The following table records the problem and the resolution.
Issue
Investigation
Result
WebUI password change became stuck
Tested Account → Change Password
Save did not complete
Problem persisted in Private Browsing
Tested a normal Firefox window
Problem persisted
No recent WebUI journal entries
Checked the systemd journal
No entries returned
Browser reported Uncaught DOMException
Inspected Firefox Developer Tools
Error observed; exact source not identified
Password could not be changed through the WebUI
Used the Open5GS account model directly
Password update succeeded

Final status
The following tasks have been completed:
Open5GS v2.8.0 installed.
MongoDB 8.0.32 installed and running.
Compatible Linux kernel 6.8.0-146-generic configured.
Open5GS WebUI installed.
WebUI systemd service enabled and running.
WebUI accessible at http://localhost:9999.
Administrator password successfully updated through the Open5GS account model.
Remaining work: The browser-side DOMException has not been fully diagnosed. The direct password-update procedure provided a workaround for the immediate password-change problem.
The next major setup task is to configure a subscriber in the WebUI and then continue with UERANSIM configuration, including matching the PLMN and TAC values between Open5GS and UERANSIM.



