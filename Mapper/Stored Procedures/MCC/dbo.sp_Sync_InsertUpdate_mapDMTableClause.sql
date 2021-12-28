CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDMTableClause
								(
	@mapJobsID				int, 
	@mapDMTableID			int, 
	@mapDMFromClauseID		int, 
	@mapDMWhereClauseID		int, 
	@DataChangeDate			smalldatetime
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


IF NOT EXISTS(SELECT mapJobsID FROM mapDMTableClause WHERE mapJobsID = @mapJobsID AND mapDMTableID = @mapDMTableID)
	BEGIN

		INSERT INTO [mapDMTableClause](
			[mapJobsID], 
			[mapDMTableID], 
			[mapDMFromClauseID], 
			[mapDMWhereClauseID], 
			[DataChangeDate]
			)
		VALUES(
				@mapJobsID				,
				@mapDMTableID			,
				@mapDMFromClauseID		,
				@mapDMWhereClauseID		,
				@DataChangeDate
			)

	END
ELSE
	BEGIN

		--Update
		UPDATE	mapDMTableClause
		SET		mapDMFromClauseID = @mapDMFromClauseID,
				mapDMWhereClauseID = @mapDMWhereClauseID,
				DataChangeDate = @DataChangeDate
		WHERE	mapJobsID = @mapJobsID
		AND		mapDMTableID = @mapDMTableID
		AND		(
					mapDMFromClauseID != @mapDMFromClauseID
				OR	mapDMWhereClauseID != @mapDMWhereClauseID
				)
	END

	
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
