CREATE PROCEDURE [dbo].[sp_JobLogic_VWB_Aramark_TrailorRecord]
       (  
        @intClientID  as int,   
        @intJobID    as int,  
        @intSystemID as int
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose :	This Proc will create the Trailer Record.
  
Table(s):	DataIOGeneric		
   			 
Inputs  :   mapClientID  
			   mapJobID  
    
Returns :   None  
  
Authors :	Ben Knox		10/21/2011  
  
History:    

Notes:
*******************************************************************/  
  
DECLARE @intError			   int  
DECLARE @varMessage			varchar(2000)  
DECLARE @varSPName			varchar(100)  
DECLARE @varLogMsg			varchar(255)
DECLARE @varDWGroupID		varchar(20)
DECLARE @intYear           int;
DECLARE @intNextMonth      int;
DECLARE @varNextMonth      varchar(2)
DECLARE @varDay            varchar(2)
DECLARE @varDate           varchar(255)
DECLARE @intJobRunLogID  int          
DECLARE @intTestMode  int          
DECLARE @intAuditMode  int          
DECLARE @intTrackChanges int                
DECLARE @vcRegValue   varchar(255)          
DECLARE @varParamList  varchar(200) 

/*************************************************************************          
 GET JOB PARAMETERS          
*************************************************************************/          
SET @varLogMsg = 'Get Job Parameters'          
          
EXEC sp_mapGetDBRegValue @intClientID,           
       @intJobID,           
       'CurrentJobRunLogID',          
       @vcRegValue OUTPUT          
                 
SET  @intJobRunLogID = @vcRegValue          

SELECT @intTestMode  = TestMode,          
  @intAuditMode  = AuditMode,          
  @intTrackChanges = OutBoundChangesOnly          
FROM mapJobsPrefs           
WHERE mapJobsID   = @intJobID          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  

/******************************************************************  
   Create Trailer Record
*******************************************************************/  
   
SET @varLogMsg = 'Creating Trailer record'

INSERT INTO DataIOGeneric 
     ( mapJobID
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
      ,Field9
     ) 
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
      ,' '                    --[Field2]
      ,(SELECT RIGHT('0000000000000' + (REPLACE(CAST(SUM(BillPremiumAmount) as varchar), '.', '')), 13) FROM DataIOVwbBilling WHERE mapJobID=@intJobID AND mapJobRunLogID=@intJobRunLogID)   --[Field3]
      ,'0000000000000'        --[Field4]
      ,(SELECT RIGHT('000000000' + CAST(COUNT(*) as varchar), 9) FROM DataIOGeneric WHERE mapJobID=@intJobID AND mapJobRunLogID=@intJobRunLogID)   --[Field5]
      ,' '                    --[Field6]
      ,'0000000000000'        --[Field7]
      ,' '                    --[Field8]
      ,'UNUMTLARAM'           --[Field9]
     

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END     

/******************************************************************  
    
*******************************************************************/  
   
SET @varLogMsg = ' '
  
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
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
