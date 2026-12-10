import catalog from "@/features/versions/catalog.generated.json";
import {requireAdminPageContext} from "@/features/dashboard/server/guard";
import {SectionHeading} from "@/features/dashboard/components/SectionHeading";
import {findDashboardSection} from "@/features/dashboard/sections";
import {VersionCatalog} from "@/features/versions/VersionCatalog";

export default async function WebsiteVersionsPage() {
  await requireAdminPageContext();
  return (
    <section className="admin-page">
      <SectionHeading section={findDashboardSection("versioni-sito-web")!} />
      <VersionCatalog catalog={catalog} capturedAt={process.env.ADMIN_VERSION_CATALOG_BUILT_AT} />
    </section>
  );
}
