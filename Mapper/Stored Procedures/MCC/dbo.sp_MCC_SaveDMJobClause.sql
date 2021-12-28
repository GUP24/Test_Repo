CREATE PROCEDURE stage.sp_MCC_SaveDMJobClause
								(
								@intJobsID 				int,
								@intDMTableID			int,
								@intFromClauseID		int,
								@intWhereClauseID		int,
								@intDefFromClauseID 	int,
								@intDefWhereClauseID	int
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

								
IF	@intDefFromClauseID >=0
	BEGIN
		--We will update the Clause for the Defualt
		IF	@intDefFromClauseID > 0
			BEGIN
				--Update the Values for the Default
				IF EXISTS(SELECT	mapDMFromClauseID
								FROM	mapDMTableClause TC
								WHERE	mapJobsID = -1
								AND		mapDMTableID = @intDMTableID)
					BEGIN
					
						UPDATE	TC
						SET		mapDMFromClauseID = @intDefFromClauseID,
								mapDMWhereClauseID = @intDefWhereClauseID
						FROM	mapDMTableClause TC
						WHERE	mapJobsID = -1
						AND		mapDMTableID = @intDMTableID

					END
				ELSE
					BEGIN
					
						INSERT INTO mapDMTableClause
							(mapJobsID, mapDMTableID, mapDMFromClauseID, mapDMWhereClauseID)
						VALUES
							(-1, @intDMTableID, @intDefFromClauseID, @intDefWhereClauseID)

					END
								

			END
		ELSE
			BEGIN
				--Check to see if they are sending a Zero
				IF	@intDefFromClauseID = 0
					BEGIN
						--We will delete this record for the Default
						DELETE	TC
						FROM	mapDMTableClause TC
						WHERE	mapJobsID = -1
						AND		mapDMTableID = @intDMTableID

					END	
			END
	END
	
IF @intFromClauseID >= 0
	BEGIN
		--Update the Job Sepecfic Clause
		IF @intFromClauseID > 0
			BEGIN
				IF EXISTS(SELECT	mapDMFromClauseID
								FROM	mapDMTableClause TC
								WHERE	mapJobsID = @intJobsID
								AND		mapDMTableID = @intDMTableID)

					BEGIN
					
						--Update the Values		
						UPDATE	TC
						SET		mapDMFromClauseID = @intFromClauseID,
								mapDMWhereClauseID = @intWhereClauseID
						FROM	mapDMTableClause TC
						WHERE	mapJobsID = @intJobsID
						AND		mapDMTableID = @intDMTableID

					END
				ELSE
					BEGIN
					
						INSERT INTO mapDMTableClause
							(mapJobsID, mapDMTableID, mapDMFromClauseID, mapDMWhereClauseID)
						VALUES
							(@intJobsID, @intDMTableID, @intFromClauseID, @intWhereClauseID)

					END
			END
		ELSE
			BEGIN
				--Delete the Clause for the Job DM Table		
				DELETE	TC
				FROM	mapDMTableClause TC
				WHERE	mapJobsID = @intJobsID
				AND		mapDMTableID = @intDMTableID
			END
	
	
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
