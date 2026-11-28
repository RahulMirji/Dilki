import Link from "next/link";
import { Icon } from "@/components/icons";
export default function NotFound() {
  return (
    <div className="standalone-state">
      <span className="empty-icon">
        <Icon name="inbox" width="30" height="30" />
      </span>
      <h1>This page isn’t here.</h1>
      <p>The application or page could not be found.</p>
      <Link className="button primary" href="/">
        Back to overview
      </Link>
    </div>
  );
}
