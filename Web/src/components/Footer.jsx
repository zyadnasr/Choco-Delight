export default function Footer({ rtl, onNavigate }) {
  return <footer><span>© 2026 Choco Delight</span><div><a onClick={() => onNavigate('home')}>{rtl ? 'تسوق' : 'Shop'}</a><a onClick={() => onNavigate('categories')}>{rtl ? 'المجموعات' : 'Collections'}</a><a onClick={() => onNavigate('contact')}>{rtl ? 'للجملة' : 'Wholesale'}</a><a onClick={() => onNavigate('contact')}>{rtl ? 'تواصل معنا' : 'Contact'}</a></div></footer>;
}
