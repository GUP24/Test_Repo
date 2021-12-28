CREATE PROCEDURE stage.sp_MCC_GetDMJobClause
								(
								@intJobsID 				int,
								@intDMTableID			int,
								@intFromClauseID		int	OUTPUT,
								@intWhereClauseID		int	OUTPUT,
								@intDefFromClauseID 	int	OUTPUT,
								@intDefWhereClauseID	int	OUTPUT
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


/*******
	Set the Default Values
*******/
SELECT	@intFromClauseID = -1,
		@intWhereClauseID = -1,
		@intDefFromClauseID = -1,
		@intDefWhereClauseID = -1

/**********
	Get the Default
	
	@intJobsID 				int,
	@intDMTableID			int,
		@intFromClauseID		int	OUTPUT,
		@intWhereClauseID		int	OUTPUT,
		@intDefFromClauseID 	int	OUTPUT,
		@intDefWhereClauseID	int	OUTPUT
***********/
SELECT	@intDefFromClauseID = mapDMFromClauseID,
		@intDefWhereClauseID = mapDMWhereClauseID
FROM	mapDMTableClause
WHERE	mapJobsID = -1
AND		mapDMTableID = @intDMTableID

/***********
	Get the Custom Clause for the Job
***********/
SELECT	@intFromClauseID = mapDMFromClauseID,
		@intWhereClauseID = mapDMWhereClauseID
FROM	mapDMTableClause
WHERE	mapJobsID = @intJobsID
AND		mapDMTableID = @intDMTableID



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
