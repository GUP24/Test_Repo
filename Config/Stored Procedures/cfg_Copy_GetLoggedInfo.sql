SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'dbo.cfg_Copy_GetLoggedInfo') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure dbo.cfg_Copy_GetLoggedInfo
GO
/***********************************************************************************************
MODIFICATION HISTORY
                                 
8/12/2002	Yevgeniy Belov

                gets info from LOG tables.
************************************************************************************************/


CREATE PROCEDURE dbo.cfg_Copy_GetLoggedInfo (
    @JobNumber int = null
)
WITH ENCRYPTION

AS 

IF ((@JobNumber = 0) OR (@JobNumber IS NULL))
/* occurs when there is an "Internal SQL error". Pass "internal error" msg (msgID = 1000) back */
    begin
        SELECT 0 AS CNFCopyJobLogID, 1 AS CNFJobFailed, CNFMessageType, CNFMessage 
        FROM CNF_CopyMessages_SYS 
        WHERE CNFMessageNumber = 1000 
    end 
ELSE
    begin
        SELECT CL.CNFCopyJobLogID, CL.CNFJobFailed, CMSYS.CNFMessageType, CMSYS.CNFMessage 
        FROM CNF_CopyLog AS CL 
        INNER JOIN (CNF_CopyLogMessages AS CLM INNER JOIN CNF_CopyMessages_SYS AS CMSYS 
                                        ON CLM.CNFMessageNumber = CMSYS.CNFMessageNumber) 
        ON CL.CNFCopyJobLogID = CLM.CNFCopyJobLogID 
        WHERE CL.CNFCopyJobLogID = @Jobnumber 
        ORDER BY CLM.CNFSequence
    end


/* this statement return a bunch of extra fields that are not used by ASP */
/*
SELECT [Log].CNFCopyJobLogID, CNFJobRunDate, CNFJobFailed, [Log].AuditLogonID, CNFSPName, CNFSourceServer, CNFDestServer, 
       CNFSourceEmployer, CNFDestEmployer, ltrim(isnull(CNFParam1Name,'')) AS CNFParamlist, List.CNFMessageNumber, 
       List.CNFMessageType, CNFSysErrORMessage, CNFCopyLogMSgsID, CNFMessage 
FROM CNF_CopyLog AS [Log] 
INNER JOIN (CNF_CopyLogMessages INNER JOIN CNF_CopyMessages_SYS AS List 
                                ON CNF_CopyLogMessages.CNFMessageNumber=List.CNFMessageNumber) 
ON [Log].CNFCopyJobLogID=CNF_CopyLogMessages.CNFCopyJobLogID 
WHERE [Log].CNFCopyJobLogID=@Jobnumber 
ORDER BY CNFSequence
*/

RETURN