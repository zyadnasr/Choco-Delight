export default function PageTitle({ title, onBack }) {
  return <div className="page-title"><button onClick={onBack}>←</button><h1>{title}</h1></div>;
}
