   
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_util_ErrorReport_GetSummaryCounts]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_util_ErrorReport_GetSummaryCounts]
GO
  
    
CREATE PROCEDURE [dbo].[sp_util_ErrorReport_GetSummaryCounts]    
  (    
    @JobsID		 as int
  )    
    
    
AS    
    
    
/***************************************************************************************    
Purpose : This Proc will get a summary of the warnings and errors to be used in 
		  creating error report for the job passed in
    
Inputs  :   @JobsID	as int
      
Returns :   None    
    
Authors : Eric Vaughn   06/19/2008    
    
History: Eric Vaughn   06/19/2008  Created    
       
Notes:      
    

SAMPLE:

DECLARE @JobsID as int

SET @JobsID = 513
sp_util_ErrorReport_GetSummaryCounts @JobsID
                
*******************************************************************/    


SELECT COUNT(me.[RecordID]) AS ErrCount,me.[ErrorType],me.[mapErrorCodesID],mec.[ErrorDescription]
FROM mapErrors me
INNER JOIN mapErrorCodes mec on mec.[mapErrorCodesID]=me.[mapErrorCodesID]
WHERE me.[mapJobsID]=@JobsID 
GROUP BY me.[ErrorType],me.[mapErrorCodesID],mec.[ErrorDescription]
ORDER BY me.[ErrorType] DESC,me.[mapErrorCodesID]
