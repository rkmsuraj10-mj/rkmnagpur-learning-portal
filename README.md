# RKM Nagpur Learning Portal

Static student examination portal for Ramakrishna Math Nagpur, with a Supabase-backed administration area.

## Existing student pages
- `index.html` — existing Hindi examination portal with three subject categories.
- `rkmnagpur.html` — Ramakrishna Math Nagpur information page.

## Administration system
- `admin/login.html` — Supabase Auth sign-in.
- `admin/index.html` — dashboard, result reports, CSV export and question-bank management.
- `admin/assets/` — admin application, styles and public Supabase configuration.
- `supabase/schema.sql` — schema, RLS policies, public question RPC and server-side score submission RPC.

All work is on `feature/supabase-admin-system`. The production `main` branch and its existing pages have not been modified.

## Supabase setup
1. Create a Supabase project.
2. Run the complete `supabase/schema.sql` in Supabase Dashboard → SQL Editor.
3. Copy Project URL and anon/publishable key from Project Settings → API.
4. Add them to `admin/assets/supabase-config.js`. Never use a service-role/secret key in frontend code.
5. In Authentication → Users, create exactly one administrator.
6. Assign trusted `app_metadata.role = "admin"` to this user through the Supabase dashboard or trusted server-side Admin API. Do not use user-editable `user_metadata`.
7. Configure the GitHub Pages URL in Authentication → URL Configuration.
8. Add question records using the Question Bank in the admin console.

## GitHub Pages
GitHub Pages hosts static files; browser pages connect directly to Supabase using the public anon/publishable key. GitHub Pages does not run server-side code. Review the feature branch and merge only when approved. Then enable Pages for the selected deployment branch. Admin sign-in is at `/admin/login.html`.

## Security design
- Never commit the Supabase service-role/secret key.
- RLS restricts result reads and all question-bank management to trusted admin JWTs.
- Student browser can call `get_active_questions`, which returns question text/options without answer keys.
- Student browser submits selected options to `submit_exam_result`; Supabase calculates the score against the private answer key and stores the result.
- Students have no direct table insert/update/delete access to results.
- Create only one administrator account, enable MFA, and keep recovery credentials secure.

## Important current integration status
The admin interface and Supabase database layer are created. The existing student quiz page has not yet been migrated to load questions from Supabase and submit attempts through the scoring RPC. Until that student-page integration and initial question import are completed, the dashboard will not contain results from the existing quiz. The existing embedded quiz remains available and unchanged at this stage.

## Local preview
Run `python -m http.server 8000` from the repository root and visit `http://localhost:8000/admin/login.html`.
