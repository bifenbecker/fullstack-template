import { z } from "zod";
import { zExampleCreate } from "@/shared/api";

export const createExampleSchema = z.object({ value: z.string().trim() }).pipe(zExampleCreate);
