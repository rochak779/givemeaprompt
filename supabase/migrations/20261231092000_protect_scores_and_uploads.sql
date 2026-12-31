-- Scores, counts, badges and streaks are kept by triggers, which run as the
-- database owner and aren't affected by these grants. People can still change
-- the parts of their own rows that are theirs to change.

REVOKE INSERT, UPDATE ON public.profiles FROM anon, authenticated;
GRANT UPDATE (username, avatar_url) ON public.profiles TO authenticated;

REVOKE INSERT, UPDATE ON public.prompts FROM anon, authenticated;
GRANT INSERT (title, prompt_text, model, custom_model_name, expected_output, attachments, author_id),
      UPDATE (title, prompt_text, model, custom_model_name, expected_output, attachments)
  ON public.prompts TO authenticated;

REVOKE INSERT, UPDATE ON public.user_badges FROM anon, authenticated;
REVOKE INSERT, UPDATE ON public.user_streaks FROM anon, authenticated;

-- Joining a challenge always starts from zero
REVOKE INSERT, UPDATE ON public.user_challenges FROM anon, authenticated;
GRANT INSERT (user_id, challenge_id, progress) ON public.user_challenges TO authenticated;
DROP POLICY "Users can join challenges" ON public.user_challenges;
CREATE POLICY "Users can join challenges" ON public.user_challenges
  FOR INSERT WITH CHECK (auth.uid() = user_id AND progress = 0);

-- Uploads go in the person's own folder, with the same size and type limits the app shows
DROP POLICY "Authenticated users can upload attachments" ON storage.objects;
CREATE POLICY "Users can upload attachments to their own folder" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'prompt-attachments' AND auth.uid()::text = (storage.foldername(name))[1]);

UPDATE storage.buckets
SET file_size_limit = 20971520, -- 20 MB
    allowed_mime_types = ARRAY[
      'application/pdf',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'image/jpeg', 'image/png', 'image/gif', 'image/webp',
      'video/mp4', 'video/webm', 'video/quicktime'
    ]
WHERE id = 'prompt-attachments';
