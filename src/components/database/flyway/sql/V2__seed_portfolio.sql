INSERT INTO person (
  id, first_name, last_name, display_name, role, avatar, email, phone, location, languages
) VALUES (
  1,
  'Éder',
  'Brito',
  'Éder Brito',
  'Lead Site Reliability Engineer',
  '/images/avatar.jpg',
  'britoederr@gmail.com',
  '5561995742720',
  'America/Sao_Paulo',
  ARRAY['English', 'Portuguese']
);

INSERT INTO social_link (person_id, sort_order, name, icon, link, essential) VALUES
  (1, 1, 'GitHub', 'github', 'https://github.com/britoederr', true),
  (1, 2, 'LinkedIn', 'linkedin', 'https://www.linkedin.com/in/ederbrito/', true),
  (1, 3, 'Email', 'email', 'mailto:britoederr@gmail.com', true),
  (1, 4, 'WhatsApp', 'whatsapp', 'https://wa.me/5561995742720', true);

SELECT setval(pg_get_serial_sequence('social_link', 'id'), (SELECT MAX(id) FROM social_link));

INSERT INTO newsletter (id, display, title, description) VALUES (
  1,
  false,
  'Subscribe to Éder''s Newsletter',
  'My weekly newsletter about reliability and engineering'
);

INSERT INTO home_page (
  id, path, image, label, title, description, headline,
  featured_display, featured_title, featured_href, subline
) VALUES (
  1,
  '/',
  '/images/og/home.jpg',
  'Home',
  'Éder Brito''s Portfolio',
  'Portfolio website showcasing my work as a Lead Site Reliability Engineer',
  'Building reliable systems at cloud scale',
  false,
  '',
  '/work',
  'I''m Éder Brito, a Lead Site Reliability Engineer with 10+ years of experience designing, securing, and operating highly available cloud-native platforms across AWS, GCP, and OCI.'
);

INSERT INTO about_page (
  id, path, label, title, description,
  toc_display, toc_sub_items, avatar_display, calendar_display, calendar_link,
  intro_display, intro_title, intro_description,
  work_display, work_title,
  studies_display, studies_title,
  technical_display, technical_title
) VALUES (
  1,
  '/about',
  'About',
  'About – Éder Brito',
  'Meet Éder Brito, Lead Site Reliability Engineer from America/Sao_Paulo',
  false,
  false,
  true,
  false,
  'https://cal.com',
  true,
  'Introduction',
  'Expert Site Reliability Engineer and DevOps Leader with 10+ years of experience in IT, designing, securing, and operating highly available, cloud-native platforms at a global scale. Proven track record of leading SRE initiatives, defining reliability standards, and acting as a technical role model across distributed teams. Deep expertise in Kubernetes, service mesh technologies, cloud security, observability, and automation in multi-cloud environments (AWS, GCP, Azure, OCI). Strong stakeholder manager with a proactive approach to incident prevention, system resilience, and continuous improvement.',
  true,
  'Work Experience',
  true,
  'Education & Certifications',
  true,
  'Technical Skills'
);

INSERT INTO experience (id, sort_order, company, timeframe, role)
OVERRIDING SYSTEM VALUE
VALUES
  (1, 1, '', '2025 – Present', 'Lead Site Reliability Engineer'),
  (2, 2, '', '2021 – 2025', 'Senior Site Reliability Engineer'),
  (3, 3, '', '2021', 'Site Reliability Engineer'),
  (4, 4, 'Company Hero', '2021', 'DevOps Engineer'),
  (5, 5, 'CAU/BR', '2014 – 2021', 'Infrastructure Analyst');

INSERT INTO experience_achievement (experience_id, sort_order, body) VALUES
  (1, 1, 'Act as technical lead and role model for SRE best practices across a global, multi-cloud environment (AWS, GCP, OCI).'),
  (1, 2, 'Own SRE roadmap execution, aligning reliability, security, and scalability initiatives with business and engineering stakeholders.'),
  (1, 3, 'Led architectural decisions for Kubernetes-based platforms, defining standards for deployment, observability, and availability.'),
  (1, 4, 'Designed and implemented automated disaster recovery and ransomware resilience solutions using Terraform, Go, and Python.'),
  (1, 5, 'Drove adoption of proactive incident management, improving detection, response times, and overall system reliability.'),
  (1, 6, 'Mentored senior and mid-level engineers, fostering a strong SRE culture focused on ownership, collaboration, and continuous learning.'),
  (2, 1, 'Led mission-critical ransomware recovery initiative, designing fully automated failover infrastructure from the ground up.'),
  (2, 2, 'Standardized CI/CD pipelines across hundreds of repositories, significantly improving deployment consistency and developer experience.'),
  (2, 3, 'Built and operated Kubernetes-based observability platforms (Prometheus, Grafana, Loki), enabling proactive monitoring and performance optimization.'),
  (2, 4, 'Automated infrastructure provisioning, DNS, and backup workflows using Terraform and custom Go/Python tooling.'),
  (2, 5, 'Facilitated incident war rooms and post-incident reviews, reducing MTTR and improving cross-team collaboration.'),
  (3, 1, 'Enabled Infrastructure as Code adoption by importing and standardizing AWS resources with Terraform.'),
  (3, 2, 'Improved incident response processes and operational readiness through structured on-call and escalation practices.'),
  (4, 1, 'Designed and implemented CI/CD pipelines using GitHub Actions to improve deployment speed and reliability.'),
  (4, 2, 'Integrated monitoring and alerting solutions to enhance system stability and operational visibility.'),
  (5, 1, 'Worked building OpenSource solutions for the Brazilian public sector.'),
  (5, 2, 'Implemented observability platforms and ITIL-aligned service catalogs to professionalize IT operations.');

SELECT setval(pg_get_serial_sequence('experience', 'id'), (SELECT MAX(id) FROM experience));
SELECT setval(pg_get_serial_sequence('experience_achievement', 'id'), (SELECT MAX(id) FROM experience_achievement));

INSERT INTO institution (sort_order, name, description) VALUES
  (1, 'Faculdade Metropolitana – Brazil', 'MBA in Software Engineering (2021).'),
  (2, 'Universidade do Distrito Federal – Brazil', 'Bachelor''s in IT Management (2020).'),
  (
    3,
    'Certifications',
    'AWS Certified Solutions Architect – Associate · AWS Certified Developer – Associate · AWS Cloud Practitioner · KCNA: Kubernetes and Cloud Native Associate · ITIL® v4 Foundation · COBIT 2019 Foundation'
  );

INSERT INTO skill (id, sort_order, title, description)
OVERRIDING SYSTEM VALUE
VALUES
  (
    1,
    1,
    'Cloud & Orchestration',
    'Multi-cloud architecture and operations across AWS, GCP, and OCI. Container orchestration with Kubernetes, Docker, and Helm; eBPF networking with Cilium and Hubble.'
  ),
  (
    2,
    2,
    'IaC & Automation',
    'Infrastructure as Code with Terraform and Pulumi. Custom automation and tooling built with Python, Go, and Bash.'
  ),
  (
    3,
    3,
    'Observability & Reliability',
    'Full observability stack: metrics with Prometheus and Grafana, logs with Loki and FluentBit, traces with OTEL Collectors, Tempo, and Jaeger. Deep experience in incident response, disaster recovery, and resilience engineering.'
  ),
  (
    4,
    4,
    'CI/CD & Security',
    'Pipelines with GitLab CI, GitHub Actions, and Jenkins across hundreds of repositories. Cloud security via IAM, RBAC, and secrets management with HashiCorp Vault. ITIL v4 and COBIT 2019 certified.'
  ),
  (
    5,
    5,
    'Programming Languages',
    $prog$Python is my primary language, with prior experience as a Python developer building applications, automation, and integrations. I have developed APIs, data processing workflows, and internal tools, and continue to use Python extensively for cloud automation, observability, and reliability engineering tasks.

I also have solid experience with Go, where I built performant services and developed custom Kubernetes operators to extend and automate cluster behavior. This includes working with controller patterns, reconciliation loops, and cloud-native design principles.

Additionally, I write advanced Bash and PowerShell scripts for automation and CI/CD workflows, and work extensively with Infrastructure as Code using Terraform. My programming work is focused on improving system reliability, scalability, and developer experience across AWS, GCP, and Azure environments.$prog$
  );

INSERT INTO skill_tag (skill_id, sort_order, name, icon) VALUES
  (1, 1, 'AWS', 'aws'),
  (1, 2, 'GCP', 'gcp'),
  (1, 3, 'Kubernetes', 'kubernetes'),
  (1, 4, 'Docker', 'docker'),
  (1, 5, 'Helm', 'helm'),
  (1, 6, 'Cilium', 'kubernetes'),
  (2, 1, 'Terraform', 'terraform'),
  (2, 2, 'Pulumi', 'pulumi'),
  (2, 3, 'Python', 'python'),
  (2, 4, 'Go', 'go'),
  (3, 1, 'Prometheus', 'prometheus'),
  (3, 2, 'Grafana', 'grafana'),
  (4, 1, 'GitLab CI', 'gitlab'),
  (4, 2, 'GitHub Actions', 'githubactions'),
  (4, 3, 'Jenkins', 'jenkins'),
  (4, 4, 'Vault', 'vault'),
  (5, 1, 'Python', 'python'),
  (5, 2, 'Go', 'go'),
  (5, 3, 'Bash', 'bash'),
  (5, 4, 'PowerShell', 'powershell'),
  (5, 5, 'Terraform', 'terraform');

SELECT setval(pg_get_serial_sequence('skill', 'id'), (SELECT MAX(id) FROM skill));
SELECT setval(pg_get_serial_sequence('skill_tag', 'id'), (SELECT MAX(id) FROM skill_tag));

INSERT INTO blog_page (id, path, label, title, description) VALUES (
  1,
  '/blog',
  'Blog',
  'Writing about reliability, DevOps, and engineering...',
  'Read what Éder Brito has been up to recently'
);

INSERT INTO work_page (id, path, label, title, description) VALUES (
  1,
  '/work',
  'Work',
  'Projects – Éder Brito',
  'SRE and infrastructure projects by Éder Brito'
);

INSERT INTO gallery_page (id, path, label, title, description) VALUES (
  1,
  '/gallery',
  'Gallery',
  'Photo gallery – Éder Brito',
  'A photo collection by Éder Brito'
);

INSERT INTO gallery_image (sort_order, src, alt, orientation) VALUES
  (1, '/images/gallery/horizontal-1.jpg', 'image', 'horizontal'),
  (2, '/images/gallery/vertical-4.jpg', 'image', 'vertical'),
  (3, '/images/gallery/horizontal-3.jpg', 'image', 'horizontal'),
  (4, '/images/gallery/vertical-1.jpg', 'image', 'vertical'),
  (5, '/images/gallery/vertical-2.jpg', 'image', 'vertical'),
  (6, '/images/gallery/horizontal-2.jpg', 'image', 'horizontal'),
  (7, '/images/gallery/horizontal-4.jpg', 'image', 'horizontal'),
  (8, '/images/gallery/vertical-3.jpg', 'image', 'vertical');
