export default function ArabicText({ children, className = '', as: Tag = 'p' }) {
  return <Tag className={`arabic ${className}`} lang="ar" dir="rtl">{children}</Tag>;
}
