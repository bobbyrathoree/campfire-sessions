interface MonumentButtonProps {
  label: string;
  icon?: string;
  onClick: () => void;
  variant?: 'primary' | 'secondary';
  disabled?: boolean;
}

export default function MonumentButton({
  label,
  icon,
  onClick,
  variant = 'primary',
  disabled = false,
}: MonumentButtonProps) {
  const isPrimary = variant === 'primary';

  return (
    <button
      onClick={onClick}
      disabled={disabled}
      className={`
        inline-flex items-center gap-2 rounded-full px-6 py-3 font-semibold text-sm
        transition-all duration-300 cursor-pointer
        ${isPrimary
          ? 'bg-coral text-cream shadow-[0_6px_12px_rgba(242,132,130,0.4)]'
          : 'bg-coral/12 text-coral'
        }
        ${disabled ? 'opacity-50 cursor-not-allowed' : 'hover:scale-[1.02] active:scale-[0.98]'}
      `}
    >
      <span>{label}</span>
      {icon && <span>{icon}</span>}
    </button>
  );
}
