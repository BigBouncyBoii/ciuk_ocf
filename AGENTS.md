# Ticket documentation

Whenever you finish a FreeScout ticket, create or update its own `tickets/<ticket-number>-<short-slug>/README.md` in the same change. Use the FreeScout ticket number so the team can trace the work when writing its final report.

Record the ticket subject, affected nodes or services, and the symptom the user reported. Explain the root cause, the evidence that identified it, and what you changed. Include the verification commands and their observed results. Record whether the fix was tested after a reboot and any remaining follow-up.

For duplicate tickets, give each its own directory and link to the README for the underlying fix. Keep credentials and other secrets out of ticket records.
