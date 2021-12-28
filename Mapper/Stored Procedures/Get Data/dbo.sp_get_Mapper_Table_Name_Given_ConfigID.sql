CREATE PROCEDURE stage.sp_get_Mapper_Table_Name_Given_ConfigID
								(
								@intConfigID as int, 
								@vcTableName as varchar(255)
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   intConfigID
			vcTableName
		
Returns :   None

Authors	:	Hung Bui			03/17/2003

History:	

Notes:		

Sample:

exec 	sp_get_Mapper_Table_Name_Given_ConfigID 5, 'BeneficiaryCoveragePercents'
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	DISTINCT TableName
FROM	mapfieldconfig
WHERE	ConfigID = @intConfigID
AND		TableName LIKE @vcTableName + '%'
AND		LEN(LTRIM(RTRIM(TableName))) = LEN(@vcTableName) + 2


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
			WHEN 1 THEN 'Error There was a Problem getting the TableName.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
