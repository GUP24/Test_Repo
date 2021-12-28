CREATE PROCEDURE stage.sp_MCC_SaveNewDMClause
								(
								@intClauseTypeID		int,
								@varClauseName			varchar(50),
								@varClause				varchar(5000),
								@varTableAlias			varchar(1000)
								)


AS


/******************************************************************
Purpose :	This Proc will Save a new DM Clause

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

DECLARE	@intClauseID	int


--Get the MaxID
SELECT	@intClauseID = MAX(ISNULL(mapDMClauseID,0)) + 1
FROM	mapDMClause


--Update the TableNAme/Alias;
IF	@intClauseTypeID = 2
	SET	@varTableAlias = NULL


--Insert the new value into the database
INSERT INTO mapDMClause
	(
	mapDMClauseID,
	mapDMClauseTypeID,
	ClauseName,
	FromWhereClause,
	FromTableCommaAliasSemicolin,
	DataChangeDate
	)
VALUES
	(
	@intClauseID,
	@intClauseTypeID,
	@varClauseName,
	@varClause,
	@varTableAlias,
	GETDATE()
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
