-- Migration: create credits table with RLS policies
-- Created: 2026-03-23

CREATE TABLE IF NOT EXISTS public.credits (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  amount      numeric(12, 2) NOT NULL DEFAULT 0,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);

-- Enable Row Level Security
ALTER TABLE public.credits ENABLE ROW LEVEL SECURITY;

-- Policy: users can only view their own credits
CREATE POLICY "Users can view their own credits"
  ON public.credits
  FOR SELECT
  TO public
  USING (user_id = (SELECT auth.uid()));
