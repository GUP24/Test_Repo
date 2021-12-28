CREATE PROCEDURE stage.sp_mcc_InsertWebLogging
					(	
					@WebLoggingTypeID	int,
					@AspPage		varchar(50),
					@UserName		varchar(50),
					@Environment		varchar(50) = null,
					@EmployersID		int = null,
					@mapJobsID		int = null,
					@mapJobsQueueID		int = null,
					@AdditionalInfo		varchar(500) = null
					)

AS


/***************************************************************************
***************************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @now datetime
SET	@now = getdate()

INSERT INTO WebLogging
(	WebLoggingTypeID,
	AspPage,
	Environment,
	EmployersID,
	mapJobsID,
	mapJobsQueueID,
	AdditionalInfo,
	UserName,
	DateTimeStamp
)
VALUES
(
	@WebLoggingTypeID,
	@AspPage,
	@Environment,
	@EmployersID,
	@mapJobsID,
	@mapJobsQueueID,
	@AdditionalInfo,
	@UserName,
	@now
)



	

IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
