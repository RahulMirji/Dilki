import Link from "next/link";
import { Icon } from "../components/icon";

export default function NotFound() {
  return <div className="container not-found"><p className="eyebrow">404 · A little off the path</p><h1>Let’s get you home.</h1><p>We couldn’t find this page.<br />Your next conversation is still out there.</p><Link className="button" href="/">Back to Dilki<Icon name="arrow" width={18} height={18} /></Link></div>;
}
