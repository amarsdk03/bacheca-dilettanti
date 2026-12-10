import {useState} from "react";
import type {QueueItem} from "../contracts";

export function useDistributionSelection(href: string, queue: QueueItem[]) {
  const [state, setState] = useState<{href: string; ids: string[]}>({href, ids: []});
  if (state.href !== href) setState({href, ids: []});
  const selected = queue.filter(row => state.href === href && state.ids.includes(row.id));

  return {
    selected,
    has: (id: string) => selected.some(row => row.id === id),
    clear: () => setState({href, ids: []}),
    togglePage: (checked: boolean) => setState({href, ids: checked ? queue.map(row => row.id) : []}),
    toggle: (id: string, checked: boolean) => setState(previous => {
      const ids = previous.href === href ? previous.ids.filter(value => value !== id) : [];
      return {href, ids: checked ? [...ids, id] : ids};
    }),
  };
}
