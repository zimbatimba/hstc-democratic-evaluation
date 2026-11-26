package com.ruoyi.poll.support.domain;

import java.util.List;

import jakarta.servlet.http.HttpServletResponse;

import org.springframework.web.multipart.MultipartFile;

import com.ruoyi.poll.domain.vo.PollTargetRow;
import com.ruoyi.poll.domain.vo.PollTargetVo;

/**
 * 对象仓储（双域窄接口）
 * <p>
 * 只负责"测评对象"这一件事：列表/详情/增改/启停/删除/导入导出。
 * 服务层按需依赖本接口，而不是整个 PollDomain。
 */
public interface TargetStore
{
    List<PollTargetRow> selectTargetList(PollTargetVo query);

    PollTargetRow selectTargetById(Long batchId, Long id);

    int insertTarget(PollTargetVo target);

    int updateTarget(PollTargetVo target);

    int updateTargetStatus(Long batchId, Long id, String status);

    int deleteTargets(Long batchId, Long[] ids);

    /** 导入（Excel 列结构由域自己决定） */
    String importTargets(Long batchId, MultipartFile file) throws Exception;

    /** 下载导入模板 */
    void importTemplate(HttpServletResponse response);

    /** 导出（Excel 列结构由域自己决定） */
    void exportTargets(HttpServletResponse response, PollTargetVo query);
}