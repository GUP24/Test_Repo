create procedure stage.sp_Sync_Select_mapDMField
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



SELECT 	DMF.[mapJobsID], 
		DMF.[mapDMTableID], 
		DMF.[InsertFieldName], 
		DMF.[ColumnOrder], 
		DMF.[mapDMMapTypeID], 
		DMF.[SelectTableName], 
		DMF.[SelectTableAlias], 
		DMF.[SelectFieldName], 
		DMF.[SelectConstant], 
		DMF.[SelectSpecialFieldData], 
		DMF.[DataChangeDate] 
FROM 	[mapDMField] DMF
		INNER JOIN mapDMTable DMT
			ON DMF.mapDMTableID = DMT.mapDMTableID
		INNER JOIN mapJobsDMTable JDMT
			ON DMT.mapDMTableID = JDMT.mapDMTableID
WHERE	JDMT.mapJobsID = @intJobsID
AND		(
			DMF.mapJobsID = @intJobsID
		OR	DMF.mapJobsID = -1
		OR	DMF.mapJobsID = -2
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
