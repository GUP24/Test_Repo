create procedure [dbo].[sp_sync_All_AutomationEventLog]  
AS   
 
/******************************************************************  
Purpose : This Proc will return data for the mapBAJobAutomationEventLog table
Inputs  : None    
Returns : None  
Authors : Y Roze 11th of March 2013  
History	:
Notes	:
*******************************************************************/  
  
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

SELECT
	[EventID]
	,[FileState]
	,[mapJobsID]
	,[Directory]
	,[FileName]      
	,[DataChangeDate]
	,[QueueID]
	,[UserId] 
FROM [mapBAJobAutomationEventLog] 
order by [DataChangeDate] desc

IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
