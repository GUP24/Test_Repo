CREATE PROCEDURE stage.sp_Sync_Select_mapFieldFormats
								(
								@intEmployersID as int, 
								@intJobsID 	as int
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


SELECT 	FF.[mapFieldFormatsID], 
		FF.[mapFileFormatsID], 
		FF.[mapTablesID], 
		FF.[FieldName], 
		FF.[FieldOrder], 
		FF.[Length], 
		FF.[PositionStart], 
		FF.[Justification], 
		FF.[FileActive], 
		FF.[TableFieldLength], 
		FF.[TableActive], 
		FF.[ZeroPad], 
		FF.[CompareChanges], 
		FF.[HeaderName], 
		FF.[MinLength], 
		FF.[mapRequiredID], 
		FF.[mapFieldTypeID], 
		FF.[mapDataElementID] 
FROM 	[mapFieldFormats] FF
		INNER JOIN mapJobsFileFormats JFF ON FF.mapFileFormatsID = JFF.mapFileFormatsID
WHERE	mapJobsID = @intJobsID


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
