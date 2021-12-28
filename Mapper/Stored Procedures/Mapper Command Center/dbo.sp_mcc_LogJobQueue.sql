CREATE procedure stage.sp_mcc_LogJobQueue 
						(	
							@intJobQueueID	int,
				  			@intStart		int,
				  			@intIsError		int
				  		)

AS

/******************************************************************
Purpose :   This will process all the business Rules in order.
			This will be called from Scheduler, and look at
			the process order table.  It will process all
			the bRules that are in order, and then return back
			the last Process Order that happened, and 
			therefore it returns control back to the scheduler
			
		
Inputs  : 	JobID
			The Process order from the mapProcessOrder Table
		
Returns :   The Last ProcessOrder that occured
*******************************************************************/


DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)



/************************************
*	Make sure the values are valid
************************************/
IF	@intStart NOT IN (0,1)
	BEGIN
	SET		@intError = 2
	GOTO	ERRORHANDLER
	END
	
IF	@intIsError NOT IN (0,1)
	BEGIN
	SET		@intError = 3
	GOTO	ERRORHANDLER
	END
	
	
/***********************************************
*	Make sure it is not Starting with an Error
***********************************************/
IF	@intStart = 1
	BEGIN
	IF		@intIsError = 1
			BEGIN
			SET		@intError = 4
			GOTO	ERRORHANDLER
			END
	END


/***********************************************
*	See if the Process has started
***********************************************/
IF	@intStart = 1
	BEGIN
	
	UPDATE	mccJobQueue
	SET		StartDataChangeDate = GetDate(),
			DataChangedate = GetDate()
	WHERE	mccJobQueueID = @intJobQueueID
	
	END


/***********************************************
*	If the process has completed
***********************************************/
IF	@intStart = 0
	BEGIN
	
	IF		@intIsError = 1
			BEGIN
			
			UPDATE	mccJobQueue
			SET		Status = 99,
					DataChangedate = GetDate()
			WHERE	mccJobQueueID = @intJobQueueID
			
			END
	
	IF		@intIsError = 0
			BEGIN
			
			UPDATE	mccJobQueue
			SET		Status = 0,
					EndDataChangeDate = GetDate(),
					DataChangedate = GetDate()
			WHERE	mccJobQueueID = @intJobQueueID
			
			END

	END



IF @@ERROR != 0
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END


RETURN	1


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error running the Business Rule'
			WHEN 2 THEN 'Invalid Start Code'
			WHEN 3 THEN 'Invalid Error Status'
			WHEN 4 THEN 'The Status was Starting, and Status = Error'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN 0

go
dba.stagetodbo
go
