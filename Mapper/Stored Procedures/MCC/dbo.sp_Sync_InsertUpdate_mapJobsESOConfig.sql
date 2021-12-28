CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsESOConfig
								(
	@mapJobsESOConfigID			int, 
	@mapJobsID					int,
	@ProductBAFFCode			varchar(25),
	@OptionBAFFCode				varchar(25)
								)


AS


/******************************************************************
Purpose :	This Proc will Insert data from mapJobsESOConfig into new Mapper region

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	01/26/2009	

History:	

Notes:		


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


INSERT INTO mapJobsESOConfig(
	[mapJobsESOConfigID], 
	[mapJobsID], 
	[ProductBAFFCode],
	[OptionBAFFCode]
	)
VALUES(
	@mapJobsESOConfigID		, 
	@mapJobsID			, 
	@ProductBAFFCode		,
	@OptionBAFFCode
	)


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
			WHEN 1 THEN 'Error There was a Problem Inserting data into mapJobsESOConfig'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
