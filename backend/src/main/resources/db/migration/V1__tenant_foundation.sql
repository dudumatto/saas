SET ROLE erp_owner;
REVOKE ALL ON SCHEMA app FROM PUBLIC;
GRANT USAGE ON SCHEMA app TO erp_runtime;
CREATE TABLE app.organizations (
    id uuid PRIMARY KEY,
    name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 160),
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE app.companies (
    id uuid NOT NULL,
    organization_id uuid NOT NULL REFERENCES app.organizations(id),
    legal_name text NOT NULL CHECK (length(trim(legal_name)) BETWEEN 1 AND 200),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (organization_id, id)
);
CREATE TABLE app.branches (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    company_id uuid NOT NULL,
    name text NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 160),
    created_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (organization_id, company_id, id),
    CONSTRAINT branches_company_fk FOREIGN KEY (organization_id, company_id) REFERENCES app.companies (organization_id, id)
);
ALTER TABLE app.organizations ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.organizations FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON app.organizations USING (id = NULLIF(current_setting('app.organization_id', true), '')::uuid) WITH CHECK (id = NULLIF(current_setting('app.organization_id', true), '')::uuid);
ALTER TABLE app.companies ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.companies FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON app.companies USING (organization_id = NULLIF(current_setting('app.organization_id', true), '')::uuid) WITH CHECK (organization_id = NULLIF(current_setting('app.organization_id', true), '')::uuid);
ALTER TABLE app.branches ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.branches FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON app.branches USING (organization_id = NULLIF(current_setting('app.organization_id', true), '')::uuid) WITH CHECK (organization_id = NULLIF(current_setting('app.organization_id', true), '')::uuid);
ALTER DEFAULT PRIVILEGES FOR ROLE erp_owner IN SCHEMA app GRANT SELECT, INSERT, UPDATE ON TABLES TO erp_runtime;
GRANT SELECT, INSERT, UPDATE ON app.organizations, app.companies, app.branches TO erp_runtime;
