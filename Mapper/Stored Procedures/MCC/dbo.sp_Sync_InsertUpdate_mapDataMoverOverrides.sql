CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDataMoverOverrides
						(
							@mapDataMoverOverrideID			int,
							@mapDataMoverOverrideGroupID	int,
							@mapDataMoverID					int,
							@mapDMFromClauseID				int,
							@mapDMWhereClauseID				int
						)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	02/04/2009	

History:	

Notes:		


*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DELETE FROM mapDataMoverOverrides
WHERE mapDataMoverOverrideID = @mapDataMoverOverrideID


INSERT INTO mapDataMoverOverrides(
	[mapDataMoverOverrideID], 
	[mapDataMoverOverrideGroupID], 
	[mapDataMoverID],
	[mapDMFromClauseID],
	[mapDMWhereClauseID]
	)
VALUES(
	@mapDataMoverOverrideID		, 
	@mapDataMoverOverrideGroupID			, 
	@mapDataMoverID				,
	@mapDMFromClauseID			,
	@mapDMWhereClauseID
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
