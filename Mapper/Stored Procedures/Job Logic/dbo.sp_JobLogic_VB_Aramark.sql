CREATE PROCEDURE [stage].[sp_JobLogic_VB_Aramark]  
       (    
        @intClientID  as int,     
        @intJobID    as int,    
        @intSystemID as int,  
        @intJobRunLogID  as int,    
        @intTestMode  as int,    
        @intAuditMode  as int,    
        @intTrackChanges  as int  
        )
AS    

/******************************************************************    
Purpose :	This Proc will perform the custom logic for Aramark.    
            This includes creating the trailer record and   
            creating the effective date.  
    
Table(s):	DataIOGeneric    
         
Inputs  :   mapClientID    
			mapJobID    
      
Returns :   None    
    
Authors :	Ben Knox			08/16/2011    
    
History:    Jeremy Gannaway		12/19/2011
			-Moved logic for effective date to dynamic mapping
			-Added trailer creation 
  
Notes:  
*******************************************************************/    
    
DECLARE @intError    int    
DECLARE @varMessage  varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  

SET @varSPName = 'sp_JobLogic_VB_Aramark'     
  
/******************************************************************    
   Create Effective Date  
*******************************************************************/    
     
SET @varLogMsg = 'Creating Effective Date'  

INSERT INTO DataIOGeneric ( 
	 mapJobID  
	,mapJobRunLogID  
	,mapDirectionFlag  
	,mapSystemID  
	,mapClientID  
	,mapRecordType  
	,KeyField1  
	,KeyField2  
	,KeyField3  
	,Field1  
	,Field2  
	,Field3  
	,Field4  
	,Field5  
	,Field6  
	,Field7  
	,Field8  
	,Field9)   
SELECT  
	 @intJobID              --[mapJobID]  
	,@intJobRunLogID        --[mapJobRunLogID]  
	,0                      --[mapDirectionFlag]  
	,@intSystemID           --[mapSystemID]  
	,@intClientID           --[mapClientID]   
	,'TRL'                  --[mapRecordType]  
	,'0'                    --[KeyField1]  
	,'0'                    --[KeyField2]  
	,'0'                    --[KeyField3]   
	,'TRL'                  --[Field1]  
	,''                     --[Field2]  
	,(SELECT RIGHT('0000000000000' + CONVERT(varchar,SUM(CONVERT(int, field12))), 13) FROM DataIOGeneric WHERE mapJobID = @intJobID)  --[Field3]  
	,'0000000000000'        --[Field4]  
	,(SELECT RIGHT('000000000' + CONVERT(varchar,COUNT(*)), 9) FROM DataIOGeneric WHERE mapJobID = @intJobID)   --[Field5]  
	,''                     --[Field6]  
	,'0000000000000'        --[Field7]  
	,''                     --[Field8]  
	,'UNUMTLARAM'           --[Field9]  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
    
IF @@ERROR != 0       
 BEGIN      
  SET @intError = 1      
  GOTO ERRORHANDLER      
 END     
  
RETURN    
    
ERRORHANDLER:    
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	
  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN