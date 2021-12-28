create procedure stage.sp_Conversion_ForJobTables
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will call the conversion for all the Tables for the Job

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards	7/21/2003

History:	Christopher Richards	7/21/2003	Created
			Thuy Bui				06/21/2004	Modified
												Added FAST_FORWARD to cursor creation

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varTableName			varchar(500)
DECLARE	@intMapFileFormatsID	int
DECLARE @intBaseTranCount		int

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT

--Loop Through all the Tables that we are supposed to be tracking Changes for.
DECLARE FileFormatsCursor CURSOR FAST_FORWARD FOR

SELECT 	mapFileFormatsID
FROM 	mapJobsFileFormats
WHERE 	mapJobsID = @intJobsID
AND 	[Active]=1

OPEN FileFormatsCursor
	FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID

	WHILE @@FETCH_STATUS = 0
	BEGIN
		--Get the Table Name and the Archive Table Name
		SELECT 	DISTINCT @varTableName = TableName
		FROM 	mapTables MT
				INNER JOIN mapFieldFormats MFF 	ON MT.mapTablesID = MFF.mapTablesID
		WHERE 	mapFileFormatsID = @intMapFileFormatsID

		EXEC 	sp_Conversion	@intEmployersID, 
								@intJobsID, 
								@varTableName


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 2
				GOTO ERRORHANDLER
			END

		FETCH NEXT FROM FileFormatsCursor INTO @intMapFileFormatsID
	END

CLOSE FileFormatsCursor
DEALLOCATE FileFormatsCursor


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	/**********************************************************************************************	
	--		ROLL BACK the Transaction
	**********************************************************************************************/
	IF @@TRANCOUNT > @intBaseTranCount
		ROLLBACK TRANSACTION
		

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
