CREATE PROCEDURE [STAGE].[sp_mapGet834SegmentList]                
        (                
        @intJobID  AS INT,                
        @intJobRunLogID AS INT,                
        @int834StandardID AS INT               
                
        )                
                
AS                
                
                
/******************************************************************                
Purpose : This Proc will get Loop ID For the current Segment/ID Code                
                
Inputs  :   JobID                
                  
Returns :   None                
                
Authors : G FINN                
History:                 
                
                
                
*******************************************************************/                
                
                
DECLARE @varMessage  varchar(255)                
DECLARE @varSPName  varchar(50)                
        
    
    
begin try    
    
SELECT Distinct mapLoopID,mapSegmentID , SegmentCode,IDCode    
    FROM                 
     map834StandardSegmentsLoops      
where       
       
     map834StandardID=@int834StandardID    
    
    
    
                
END TRY                
                  
                
                
BEGIN CATCH                 
                
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)               
                
   -- Store the Error Message in the var                
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                
                   
   --This will Raise the Error with the SP Name :: Error Message Set Above                
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                
                   
   /*************************************************************************                
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                
   *************************************************************************/                
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                
                   
                   
   RAISERROR(@varMessage, 16, 1)                
                
END CATCH 