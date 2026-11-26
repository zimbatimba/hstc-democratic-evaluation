package com.ruoyi.poll.support;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.poll.mapper.PollGuardMapper;

/**
 * 生命周期守卫
 * <p>
 * 判定口径见 MODULES §3：
 * - 准备期：该届还没有 detail，可改名册/对象/权重/届；
 * - 开放期：detail 已生成，上述全部只读，只能投票或撤回下发；
 * - 冻结期：任务 status=1，一切写操作拒绝。
 *
 * @author ruoyi
 */
@Component
public class PollGuard
{
    @Autowired
    private PollGuardMapper pollGuardMapper;

    /**
     * 名册/对象/权重/届的写入口调用：本届一旦下发（存在 detail），就禁止修改。
     */
    public void assertEditable(Long batchId)
    {
        if (batchId == null)
        {
            throw new ServiceException("请先选择届");
        }
        if (pollGuardMapper.hasDispatched(batchId) > 0)
        {
            throw new ServiceException("本届已下发，名册/对象/权重已锁定；如需修改请先撤回下发");
        }
    }

    /**
     * 撤回下发、删除任务前调用：已有投票就不能动。
     */
    public void assertNoVotes(Long taskId)
    {
        int votes = pollGuardMapper.countVotes(taskId);
        if (votes > 0)
        {
            throw new ServiceException("该任务已有 " + votes + " 张投票，不能执行该操作");
        }
    }

    /**
     * 任务状态必须是进行中（0）。
     */
    public void assertRunning(Integer status)
    {
        if (status == null || status.intValue() != 0)
        {
            throw new ServiceException("任务已结束，不能再操作");
        }
    }
}
