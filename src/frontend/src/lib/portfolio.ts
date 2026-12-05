import { cache } from "react";

import type { IconName } from "@/resources/icons";
import type { About, Blog, Gallery, Home, Newsletter, Person, Social, Work } from "@/types";

import { getPool } from "./db";

type ImageRow = { src: string; alt: string; width: number; height: number };

type PortfolioRow = {
  person: {
    firstName: string;
    lastName: string;
    name: string;
    role: string;
    avatar: string;
    email: string;
    phone: string;
    location: string;
    languages: string[] | null;
  };
  social: Array<{ name: string; icon: string; link: string; essential: boolean }>;
  newsletter: Newsletter;
  home: {
    path: string;
    image: string;
    label: string;
    title: string;
    description: string;
    headline: string;
    featuredDisplay: boolean;
    featuredTitle: string;
    featuredHref: string;
    subline: string;
  };
  about: {
    path: string;
    label: string;
    title: string;
    description: string;
    tocDisplay: boolean;
    tocSubItems: boolean;
    avatarDisplay: boolean;
    calendarDisplay: boolean;
    calendarLink: string;
    introDisplay: boolean;
    introTitle: string;
    introDescription: string;
    workDisplay: boolean;
    workTitle: string;
    studiesDisplay: boolean;
    studiesTitle: string;
    technicalDisplay: boolean;
    technicalTitle: string;
    experiences: Array<{
      company: string;
      timeframe: string;
      role: string;
      achievements: string[];
      images: ImageRow[];
    }>;
    institutions: Array<{ name: string; description: string }>;
    skills: Array<{
      title: string;
      description: string;
      tags: Array<{ name: string; icon: string }>;
      images: ImageRow[];
    }>;
  };
  blog: Blog;
  work: Work;
  gallery: {
    path: string;
    label: string;
    title: string;
    description: string;
    images: Gallery["images"];
  };
};

const portfolioSql = `
SELECT jsonb_build_object(
  'person', (
    SELECT jsonb_build_object(
      'firstName', first_name,
      'lastName', last_name,
      'name', display_name,
      'role', role,
      'avatar', avatar,
      'email', email,
      'phone', phone,
      'location', location,
      'languages', languages
    )
    FROM person
    WHERE id = 1
  ),
  'social', COALESCE((
    SELECT jsonb_agg(
      jsonb_build_object(
        'name', name,
        'icon', icon,
        'link', link,
        'essential', essential
      )
      ORDER BY sort_order
    )
    FROM social_link
  ), '[]'::jsonb),
  'newsletter', (
    SELECT jsonb_build_object(
      'display', display,
      'title', title,
      'description', description
    )
    FROM newsletter
    WHERE id = 1
  ),
  'home', (
    SELECT jsonb_build_object(
      'path', path,
      'image', image,
      'label', label,
      'title', title,
      'description', description,
      'headline', headline,
      'featuredDisplay', featured_display,
      'featuredTitle', featured_title,
      'featuredHref', featured_href,
      'subline', subline
    )
    FROM home_page
    WHERE id = 1
  ),
  'about', (
    SELECT jsonb_build_object(
      'path', a.path,
      'label', a.label,
      'title', a.title,
      'description', a.description,
      'tocDisplay', a.toc_display,
      'tocSubItems', a.toc_sub_items,
      'avatarDisplay', a.avatar_display,
      'calendarDisplay', a.calendar_display,
      'calendarLink', a.calendar_link,
      'introDisplay', a.intro_display,
      'introTitle', a.intro_title,
      'introDescription', a.intro_description,
      'workDisplay', a.work_display,
      'workTitle', a.work_title,
      'studiesDisplay', a.studies_display,
      'studiesTitle', a.studies_title,
      'technicalDisplay', a.technical_display,
      'technicalTitle', a.technical_title,
      'experiences', COALESCE((
        SELECT jsonb_agg(item ORDER BY sort_order)
        FROM (
          SELECT
            e.sort_order,
            jsonb_build_object(
              'company', e.company,
              'timeframe', e.timeframe,
              'role', e.role,
              'achievements', COALESCE((
                SELECT jsonb_agg(body ORDER BY sort_order)
                FROM experience_achievement
                WHERE experience_id = e.id
              ), '[]'::jsonb),
              'images', COALESCE((
                SELECT jsonb_agg(
                  jsonb_build_object('src', src, 'alt', alt, 'width', width, 'height', height)
                  ORDER BY sort_order
                )
                FROM experience_image
                WHERE experience_id = e.id
              ), '[]'::jsonb)
            ) AS item
          FROM experience e
        ) experiences
      ), '[]'::jsonb),
      'institutions', COALESCE((
        SELECT jsonb_agg(
          jsonb_build_object('name', name, 'description', description)
          ORDER BY sort_order
        )
        FROM institution
      ), '[]'::jsonb),
      'skills', COALESCE((
        SELECT jsonb_agg(item ORDER BY sort_order)
        FROM (
          SELECT
            s.sort_order,
            jsonb_build_object(
              'title', s.title,
              'description', s.description,
              'tags', COALESCE((
                SELECT jsonb_agg(
                  jsonb_build_object('name', name, 'icon', icon)
                  ORDER BY sort_order
                )
                FROM skill_tag
                WHERE skill_id = s.id
              ), '[]'::jsonb),
              'images', COALESCE((
                SELECT jsonb_agg(
                  jsonb_build_object('src', src, 'alt', alt, 'width', width, 'height', height)
                  ORDER BY sort_order
                )
                FROM skill_image
                WHERE skill_id = s.id
              ), '[]'::jsonb)
            ) AS item
          FROM skill s
        ) skills
      ), '[]'::jsonb)
    )
    FROM about_page a
    WHERE a.id = 1
  ),
  'blog', (
    SELECT jsonb_build_object(
      'path', path,
      'label', label,
      'title', title,
      'description', description
    )
    FROM blog_page
    WHERE id = 1
  ),
  'work', (
    SELECT jsonb_build_object(
      'path', path,
      'label', label,
      'title', title,
      'description', description
    )
    FROM work_page
    WHERE id = 1
  ),
  'gallery', (
    SELECT jsonb_build_object(
      'path', g.path,
      'label', g.label,
      'title', g.title,
      'description', g.description,
      'images', COALESCE((
        SELECT jsonb_agg(
          jsonb_build_object('src', src, 'alt', alt, 'orientation', orientation)
          ORDER BY sort_order
        )
        FROM gallery_image
      ), '[]'::jsonb)
    )
    FROM gallery_page g
    WHERE g.id = 1
  )
) AS portfolio
`;

function mapPortfolio(row: PortfolioRow): {
  person: Person;
  social: Social;
  newsletter: Newsletter;
  home: Home;
  about: About;
  blog: Blog;
  work: Work;
  gallery: Gallery;
} {
  if (!row.person || !row.home || !row.about || !row.blog || !row.work || !row.gallery) {
    throw new Error("Portfolio tables are missing seed rows");
  }

  const about: About = {
    path: row.about.path,
    label: row.about.label,
    title: row.about.title,
    description: row.about.description,
    tableOfContent: {
      display: row.about.tocDisplay,
      subItems: row.about.tocSubItems,
    },
    avatar: { display: row.about.avatarDisplay },
    calendar: {
      display: row.about.calendarDisplay,
      link: row.about.calendarLink,
    },
    intro: {
      display: row.about.introDisplay,
      title: row.about.introTitle,
      description: row.about.introDescription,
    },
    work: {
      display: row.about.workDisplay,
      title: row.about.workTitle,
      experiences: row.about.experiences.map((experience) => ({
        company: experience.company,
        timeframe: experience.timeframe,
        role: experience.role,
        achievements: experience.achievements,
        images: experience.images,
      })),
    },
    studies: {
      display: row.about.studiesDisplay,
      title: row.about.studiesTitle,
      institutions: row.about.institutions,
    },
    technical: {
      display: row.about.technicalDisplay,
      title: row.about.technicalTitle,
      skills: row.about.skills.map((skill) => ({
        title: skill.title,
        description: skill.description,
        tags: skill.tags.map((tag) => ({
          name: tag.name,
          icon: tag.icon,
        })),
        images: skill.images,
      })),
    },
  };

  return {
    person: {
      ...row.person,
      location: row.person.location as Person["location"],
      languages: row.person.languages ?? [],
    },
    social: row.social.map((item) => ({
      ...item,
      icon: item.icon as IconName,
    })),
    newsletter: row.newsletter,
    home: {
      path: row.home.path,
      image: row.home.image,
      label: row.home.label,
      title: row.home.title,
      description: row.home.description,
      headline: row.home.headline,
      featured: {
        display: row.home.featuredDisplay,
        title: row.home.featuredTitle,
        href: row.home.featuredHref,
      },
      subline: row.home.subline,
    },
    about,
    blog: row.blog,
    work: row.work,
    gallery: row.gallery,
  };
}

export const getPortfolio = cache(async () => {
  const result = await getPool().query<{ portfolio: PortfolioRow }>(portfolioSql);
  const portfolio = result.rows[0]?.portfolio;
  if (!portfolio) {
    throw new Error("Portfolio query returned no row");
  }
  return mapPortfolio(portfolio);
});
