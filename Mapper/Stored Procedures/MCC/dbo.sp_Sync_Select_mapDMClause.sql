CREATE PROCEDURE stage.sp_Sync_Select_mapDMClause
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



SELECT 	DMC.[mapDMClauseID], 
		DMC.[mapDMClauseTypeID], 
		DMC.[ClauseName], 
		DMC.[FromWhereClause], 
		DMC.[FromTableCommaAliasSemicolin], 
		DMC.[DataChangeDate] 
FROM 	[mapDMClause] DMC
		INNER JOIN mapDMTableClause DMTC
			ON DMC.mapDMClauseID = DMTC.mapDMFromClauseID
		INNER JOIN mapDMTable DMT
			ON DMTC.mapDMTableID = DMT.mapDMTableID
		INNER JOIN mapJobsDMTable JDMT
			ON JDMT.mapDMTableID = DMT.mapDMTableID
WHERE	JDMT.mapJobsID = @intJobsID
AND		(
			DMTC.mapJobsID = @intJobsID
		OR 	DMTC.mapJobsID = -1
		)
UNION
SELECT 	DMC.[mapDMClauseID], 
		DMC.[mapDMClauseTypeID], 
		DMC.[ClauseName], 
		DMC.[FromWhereClause], 
		DMC.[FromTableCommaAliasSemicolin], 
		DMC.[DataChangeDate] 
FROM 	[mapDMClause] DMC
		INNER JOIN mapDMTableClause DMTC
			ON DMC.mapDMClauseID = DMTC.mapDMWhereClauseID
		INNER JOIN mapDMTable DMT
			ON DMTC.mapDMTableID = DMT.mapDMTableID
		INNER JOIN mapJobsDMTable JDMT
			ON JDMT.mapDMTableID = DMT.mapDMTableID
WHERE	JDMT.mapJobsID = @intJobsID
AND		(
			DMTC.mapJobsID = @intJobsID
		OR 	DMTC.mapJobsID = -1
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
