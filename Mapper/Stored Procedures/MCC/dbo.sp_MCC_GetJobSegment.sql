CREATE PROCEDURE stage.sp_MCC_GetJobSegment
								(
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


SELECT	a.mapJobsID, 
		a.mapSegmentID, 
		a.ActiveSegment,
		d.mapLoopID,
		d.LoopNumber, 
		d.LoopName, 
		b.SegmentName,
		RT.RecordType,
		T.TableName
FROM	mapJobsSegment a
		INNER JOIN mapSegment b
			ON a.mapSegmentID = b.mapSEgmentID
		INNER JOIN mapLoopSegment c
			ON b.mapSegmentID = c.mapSegmentID
		INNER JOIN mapLoop d
			ON c.mapLoopId = d.mapLoopID
		INNER JOIN mapTables T
			ON B.mapTablesID = T.mapTablesID
		INNER JOIN mapRecordTypes RT
			ON T.mapRecordTypesID = RT.mapRecordTypesID
where	mapJobsID = @intJobsID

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
