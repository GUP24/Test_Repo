CREATE PROCEDURE [dbo].[sp_JobLogic_VBAramark]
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
  
Authors :	Ben Knox		08/16/2011  
  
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

   

/******************************************************************  
   Create Effective Date
*******************************************************************/  
   
SET @varLogMsg = 'Creating Effective Date'

SELECT @intYear = datepart(year, getdate());
SELECT @intNextMonth = datepart(month, getdate()) + 1;
SET @varDay = '01';

IF(@intNextMonth = 1)
BEGIN
	SELECT @intYear = datepart(year, getdate()) + 1;
END;

IF(@intNextMonth <= 9)
BEGIN
	SET @varNextMonth = '0' + cast(@intNextMonth as varchar);
END;
ELSE
	SET @varNextMonth = @intNextMonth;

SELECT @varDate = CAST(@intYear as varchar) + @varNextMonth + @varDay;
UPDATE DataIOGeneric SET Field17=@varDate 
     WHERE mapJobID=@intJobID 
     AND mapJobRunLogID=@intJobRunLogID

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
