create PROCEDURE stage.sp_Sync_InsertUpdate_mapJobsFTP
								(
	@mapJobsFTPID		int, 
	@mapJobsID			int, 
	@URL				varchar(255), 
	@Description		varchar(50), 
	@UserID				varchar(20), 
	@Password			varchar(20), 
	@Path				varchar(255), 
	@GetFileName		varchar(50), 
	@DeleteFile			tinyint,
	@mapRecordTypesID	int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Richard W Collins	11/8/2004	Modified
			Updated URL length to match database from 50 to 255
			
			Richard W Collins			TD #3442
			Added RecordType

			Larry Huse QC 206609 - Increased @Path input parameter from 50 to 255 characters
									to match table definition.

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


INSERT INTO mapJobsFTP(
	[mapJobsFTPID], 
	[mapJobsID], 
	[URL], 
	[Description], 
	[UserID], 
	[Password], 
	[Path], 
	[GetFileName], 
	[DeleteFile],
	[mapRecordTypesID]
	)
VALUES(
	@mapJobsFTPID		, 
	@mapJobsID			, 
	@URL				,
	@Description		,
	@UserID				,
	ISNULL(@Password,'')		,
	@Path				,
	@GetFileName		,
	@DeleteFile			,
	@mapRecordTypesID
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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
