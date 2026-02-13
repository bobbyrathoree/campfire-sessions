interface GeometricCheckboxProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
}

export default function GeometricCheckbox({ checked, onChange }: GeometricCheckboxProps) {
  return (
    <button
      onClick={() => onChange(!checked)}
      className="flex-shrink-0 w-6 h-6 flex items-center justify-center cursor-pointer"
      aria-checked={checked}
      role="checkbox"
    >
      <div
        className={`
          w-6 h-6 rounded-sm border-2 flex items-center justify-center
          transition-all duration-300
          ${checked ? 'border-coral' : 'border-stone'}
        `}
      >
        {checked && (
          <div className="w-3.5 h-3.5 rounded-[2px] bg-coral" />
        )}
      </div>
    </button>
  );
}
