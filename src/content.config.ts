import { defineCollection, z } from 'astro:content';
import { glob } from 'astro/loaders';

const TAGS = ['3D', 'Editing', 'Code'] as const;

const works = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/works' }),
  schema: z.object({
    title: z.string(),
    tags: z.array(z.enum(TAGS)).min(1),
    date: z.coerce.date().optional(),
    summary: z.string().optional(),
    // 3D sculpt showcase: path to a Draco-compressed .glb under /public
    model: z.string().optional(),
    // Video editing breakdown: embeddable video URL (iframe src)
    video: z.string().optional(),
  }),
});

export const collections = { works };
