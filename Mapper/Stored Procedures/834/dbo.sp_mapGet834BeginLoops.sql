CREATE PROCEDURE [STAGE].[sp_mapGet834BeginLoops]                
        (                
        @intJobID  AS INT,                
        @intJobRunLogID AS INT,                
        @int834StandardID AS INT               
                
        )                
                
AS                
                
                
/******************************************************************                
Purpose : This Proc will get the list of Begin Loops for the 834 Standard                 
                
Inputs  :   JobID,JobRunLogID  ,834StandardID           
                  
Returns :   None                
                
Authors : G FINN  06/05/2011               
History:                 
                
                
                
*******************************************************************/                
                
                
DECLARE @varMessage  varchar(255)                
DECLARE @varSPName  varchar(50)                
        
    
    
BEGIN TRY    
    
SELECT     
    
SL.SegmentCode,    
SL.IDCode,    
SL.mapSegmentId,    
SL.mapLoopId ,    
LP.ParentLoopId,    
IsParent=CASE WHEN EXISTS (Select TOP 1 * FROM mapLoop WHERE ParentLoopID = LP.mapLoopID )  THEN 1 ELSE 0 END    
FROM        
 map834StandardSegmentsLoops SL    
INNER JOIN     
 maploop LP on SL.maploopid = LP.maploopid      
WHERE              
 SL.map834StandardID=@int834StandardID    
and     
 SL.BeginLoop=1    
    
    
                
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