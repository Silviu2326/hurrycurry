/*
    Hurry Curry! - a game about cooking
    Copyright (C) 2026 Hurry Curry! Contributors

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published by
    the Free Software Foundation, version 3 of the License only.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

*/

import { message_str } from "./locale.ts";
import { text_bubble } from "./map/message.ts";
import { PacketC } from "./protocol.ts";
import { System } from "./system.ts";
import { lerp_exp } from "./util.ts";

export class SPauseFilter extends System {
    state: boolean = false
    state_anim: number = 0

    override packet(p: PacketC): void {
        if (p.type == "pause")
            this.state = p.state
    }
    override tick(dt: number): void {
        this.state_anim = lerp_exp(this.state_anim, this.state ? 1 : 0, dt * 8)
    }
    override draw(ctx: CanvasRenderingContext2D): void {
        if (this.state_anim < 0.01) return
        ctx.fillStyle = `rgb(0,0,0,${this.state_anim * 0.5})`
        ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height)
    }
}
export class SPauseReason extends System {
    reason?: string

    override packet(p: PacketC): void {
        if (p.type == "pause") {
            this.reason = p.reason ? message_str(p.reason) : undefined
        }
    }

    override draw(ctx: CanvasRenderingContext2D): void {
        if (!this.reason) return
        ctx.save()
        ctx.translate(ctx.canvas.width / 2, ctx.canvas.height / 6)
        ctx.scale(2, 2)
        text_bubble(ctx, this.reason, "rgba(255, 255, 255, 0.84)", "rgb(0, 0, 0)",)
        ctx.restore()
    }
}
