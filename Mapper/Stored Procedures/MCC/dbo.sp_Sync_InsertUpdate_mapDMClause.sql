CREATE PROCEDURE stage.sp_Sync_InsertUpdate_mapDMClause
								(
	@mapDMClauseID					int, 
	@mapDMClauseTypeID				int, 
	@ClauseName						varchar(50), 
	@FromWhereClause				varchar(5000), 
	@FromTableCommaAliasSemicolin	varchar(1000), 
	@DataChangeDate					smalldatetime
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


IF NOT EXISTS(SELECT mapDMClauseID FROM mapDMClause WHERE mapDMClauseID = @mapDMClauseID)
	BEGIN

		INSERT INTO [mapDMClause](
			[mapDMClauseID], 
			[mapDMClauseTypeID], 
			[ClauseName], 
			[FromWhereClause], 
			[FromTableCommaAliasSemicolin], 
			[DataChangeDate]
			)
		VALUES(
			@mapDMClauseID					,
			@mapDMClauseTypeID				,
			@ClauseName						,
			@FromWhereClause				,
			@FromTableCommaAliasSemicolin	,
			@DataChangeDate
			)

	END

ELSE
	BEGIN
	
		--Update
		UPDATE	mapDMClause
		SET		mapDMClauseTypeID = @mapDMClauseTypeID,
				ClauseName = @ClauseName,
				FromWhereClause = @FromWhereClause,
				FromTableCommaAliasSemicolin = @FromTableCommaAliasSemicolin,
				DataChangeDate = @DataChangeDate
		WHERE	mapDMClauseID = @mapDMClauseID
		AND		(
					ISNULL(mapDMClauseTypeID,-99) != ISNULL(@mapDMClauseTypeID,-99)
				OR	ISNULL(ClauseName,'') != ISNULL(@ClauseName,'')
				OR 	ISNULL(FromWhereClause,'') != ISNULL(@FromWhereClause,'')
				OR	ISNULL(FromTableCommaAliasSemicolin,'') != ISNULL(@FromTableCommaAliasSemicolin,'')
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
