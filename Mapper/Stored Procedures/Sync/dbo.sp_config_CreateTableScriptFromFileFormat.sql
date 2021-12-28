CREATE PROCEDURE stage.sp_config_CreateTableScriptFromFileFormat
								(
								@intFileFormatID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					09/22/2004		Generate script only. Do not drop tables

Notes:		

Sample:

exec 	[dbo].[sp_config_CreateTableScriptFromFileFormat]	xxx
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varT			varchar(255)
DECLARE	@varAT			varchar(255)
DECLARE	@varATH			varchar(255)
DECLARE	@varSQL			varchar(1000)


/**********Return back the Field Formats *****/
SELECT	* 
FROM	mapFieldFormats a 
		INNER JOIN mapTables b ON a.mapTablesID = b.mapTablesID 
WHERE	mapFileFormatsID = @intFileFormatID
AND		[TableActive] = 1 
AND 	FieldName NOT IN 
		('mapEmployersID','mapJobID','mapFileLoadLogID','PersonsID', 'MapperID', 
		'CampusProductsID', 'ProductEmployerKey', 'CampusOptionsID','OptionEmployerKey',
		'CampuseeCoverageLevelsID')  
ORDER BY FieldOrder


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
			WHEN 1 THEN 'Error There was a Problem Return back the Field Formats.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
