create procedure stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_All
							(
								@intClientID			int,
								@intJobID 				int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will call the other sp_DataIO_Copy_DataIO_Inbound_to_Outbound_ stored procedures.

Inputs  :   mapJobID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
			mapClientID
		
Returns :   None

Authors	:	Bobby Viall			08/19/2010
			Jeremy Gannaway		1/6/2011
			--Added a call to sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Claim

History:	

Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)


SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_All'


EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue



SET		@varLogMsg = 'Copy DataIO client config data to DataIO tables'

EXEC	sp_DataIO_Copy_DataIO_Inbound_to_Outbound_ClientConfig	@intJobID, @intJobRunLogID, @intDirectionFlagSource, @intDirectionFlagDest

EXEC	sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Copy DataIO member demo data to DataIO tables'

EXEC	sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Member		@intJobID, @intJobRunLogID, @intDirectionFlagSource, @intDirectionFlagDest

EXEC	sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END	



SET		@varLogMsg = 'Copy DataIO member coverage data to DataIO tables'

EXEC	sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Coverage		@intJobID, @intJobRunLogID, @intDirectionFlagSource, @intDirectionFlagDest

EXEC	sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END	
	
SET		@varLogMsg = 'Copy DataIO claim data to DataIO tables'

EXEC	sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Claim			@intJobID, @intJobRunLogID, @intDirectionFlagSource, @intDirectionFlagDest
	
EXEC	sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem with sp_DataIO_Copy_DataIO_Inbound_to_Outbound_ClientConfig. '
			WHEN 2 THEN 'Error - There was a problem with sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Member. '
			WHEN 3 THEN 'Error - There was a problem with sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Coverage. '
			WHEN 4 THEN 'Error - There was a problem with sp_DataIO_Copy_DataIO_Inbound_to_Outbound_Claim. '
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
