# Supabase deployment checklist

- [ ] Create a Supabase project.
- [ ] Run schema.sql in the SQL Editor.
- [ ] Add Project URL and anon/publishable key to admin/assets/supabase-config.js.
- [ ] Create one administrator Auth user.
- [ ] Set trusted app_metadata.role = admin for that user.
- [ ] Configure Auth Site URL and allowed redirect URLs for GitHub Pages.
- [ ] Test administrator sign-in.
- [ ] Verify a non-admin account cannot read results or manage questions.
- [ ] Insert a test question and verify it appears in Question Bank.
- [ ] Enable student-page integration and submit a test result.
- [ ] Remove test data before opening the portal to students.

Never put the Supabase service-role key in frontend JavaScript or commit it to Git.
