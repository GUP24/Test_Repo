create procedure stage.sp_CustomJobLogic_GBOPHB_S10_Rewrite
(
	@intClientID		as Int,
	@intJobID			as Int,
	@intSystemID		as Int,
	@intJobRunLogID		as Int,
	@intTestMode		as Int,
	@intAuditMode		as Int,
	@intTrackChanges	as Int
) As  

/******************************************************************
Purpose : This Stored Procedure will update DataIOESO to add Events. It is a re-write of job 2662

Returns : None
                                
Authors : P Killalea 03/July/2014

History:  P Killalea 07/Aug/2014
	Added S event
    Modified many Events to read DI.EmployeeBasicLIFECoverage = ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0),

    P Killalea 22/Jan/2015
	Modified Retire3 event to Cast ChoiceAmt1 as a Decimal rather than an Int
	
	P Killalea 09/Mar/2015  QC#199922
	Added logic to each event to exclude records who have a MC.ElectionTypeCode = ('54','55','45','30','28','1','2')

	Séamus Cunningham: 08/Apr/2015  QC#199922
	Exclude records who have a MC.ElectionTypeCode = '64'
	- Added: "Build ElectionTypeCode Exclusion List"
	- Replaced: "ElectionTypeCode NOT IN ('54','55','45','30','28','1','2')"
	- With: "ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)"
	
	Larry Huse 10/30/15 - QC #204663
		Replaced hard-coded -72 days with new job registry value called CoverageEndDateDaysToInclude.
Notes:

*******************************************************************/

 Declare @intError		Int
 Declare @varMessage	varchar(255)
 Declare @varSPName		varchar(50)
 Declare @varStoredProc varchar(200)
 Declare @varLogMsg		varchar(500)
 Declare @varDWGroupID	varchar(20)
 Declare @key			varchar(30)
 Declare @DetailRecords Int
 DECLARE @iRowCount		Int

 Declare @vcRegValue varchar(255) 
 declare @CoverageEndDateDaysToInclude int


/*
 DECLARE @intClientID		int = 7024
 DECLARE @intJobID			int = 3339
 DECLARE @intJobRunLogID	int = -1
 DECLARE @intTestMode		int = 0
 DECLARE @intAuditMode		int = 0
 DECLARE @intTrackChanges	int = 1
*/

BEGIN TRY

SET @varStoredProc = object_name(@@procid)


/****************************************************************** 
Get CoverageEndDateDaysToInclude
*******************************************************************/ 

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CoverageEndDateDaysToInclude', @vcRegValue Output 

If (@vcRegValue IS NULL OR ISNumeric(@vcRegValue) = 0) 
Begin
	Set @CoverageEndDateDaysToInclude = 90
End
Else
Begin
	Set @CoverageEndDateDaysToInclude = Convert(int, @vcRegValue)
End

Set @varLogMsg = 'Get CoverageEndDateDaysToInclude' 

select @varLogMsg = @varLogMsg + ' = ' + @vcRegValue

Set @vcRegValue = NULL 

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   


/* lsh 10/30/15 - We will be using a DateAdd with this value and so we need it to be the value assigned * -1
Because we are going back in time, not forward for the number of days to include.
*/





select @CoverageEndDateDaysToInclude = @CoverageEndDateDaysToInclude * -1

Set @varLogMsg = 'Get CoverageEndDateDaysToInclude Updated Value ' + convert(varchar(10), @CoverageEndDateDaysToInclude)

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   




/************************************************
Build ElectionTypeCode Exclusion List
************************************************/
Declare @ExclusionList table (ElectionTypeCode varChar(3))

insert into @ExclusionList 
	  Select '64'
Union Select '55'
Union Select '54'
Union Select '45'
Union Select '30'
Union Select '28'
Union Select  '2'
Union Select  '1'
----------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'First 2 steps of the Track Change Logic' 
--This is due to us needing some of the TC logic completed at this point
--------------------------------------------------------------------------------------

DECLARE @intArchiveLoadLogID INT

EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @vcRegValue OUTPUT
SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)

DELETE FROM ArchiveDataIOESO
WHERE mapJobId = @intJobID

INSERT INTO ArchiveDataIOESO
SELECT *
FROM ArchiveDataIOESOHistory
WHERE
	mapArchiveBeginLogID <= @intArchiveLoadLogID
	AND mapArchiveEndLogID >= @intArchiveLoadLogID
	AND mapRecordType = 'D'
    AND mapJobId = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Flag Active Members'
--------------------------------------------------------------------------------------

UPDATE DI
SET MiscField13 = 'Active'
FROM DataIOESO DI
INNER JOIN DataIOMemberCoverage MC
	ON DI.MemberID = MC.MemberID  
		AND DI.mapJobID  = MC.mapJobID 
		AND MC.mapErrorCode IS NULL
	INNER JOIN DataIOMember ME 
		ON DI.MemberID = ME.MemberID 
		AND DI.mapJobID  = ME.mapJobID

WHERE MC.BenefitID IN ('6','7','8','9','105','110','111','119','151')
-- lsh 11/12/15 - Updated logic to use the earlier of coverage end date or termination date instead of just coverage end date.
-- QC 204663
	AND 
		case 
			when ISNULL(MC.CoverageEndDate,'1/1/9999') < ISNULL(ME.TerminationDate,'1/1/9999')
				then ISNULL(MC.CoverageEndDate,'1/1/9999')
			else
				ISNULL(ME.TerminationDate,'1/1/9999')
		end
		
		>= GETDATE()
--AND ISNULL(MC.CoverageEndDate,'1/1/9999') > GETDATE() 
AND DI.mapJobID = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Term Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'T',
	DI.TerminationDate = CONVERT(VARCHAR(20),ME.TerminationDate,101),
	DI.EmployeeBasicLIFECoverage = 
		CASE 
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate = CONVERT(VARCHAR(20),ME.TerminationDate,101)
FROM
	DataIOESO DI

	INNER JOIN ArchiveDataIOESO ARC 
		ON DI.MemberID = ARC.MemberID 
		AND DI.mapJobID = ARC.mapJobID
		
	INNER JOIN DataIOMember ME 
		ON DI.MemberID = ME.MemberID 
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC 
		ON DI.MemberID = MC.MemberID  
		AND DI.mapJobID  = MC.mapJobID 
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)
		
	INNER JOIN DataIOMemberAdditionalInfo MA 
		ON DI.MemberID = MA.MemberID 
		AND DI.mapJobID  = MA.mapJobID
		
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID  = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL AND MC8.BenefitID='8'
		
	LEFT JOIN DataIOMemberCoverage MC110
		ON DI.MemberID = MC110.MemberID
		AND ME.mapJobID  = MC110.mapJobID
		AND MC110.mapErrorCode IS NULL AND MC110.BenefitID='110'                              
WHERE
	ME.EmploymentStatusCode = '0' 
	AND MA.TerminationReason = '1'
	AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE()) 
	AND DI.mapJobID = @intJobID
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE()) AND DI.mapJobID = @intJobID
	
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Retire1 Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'R',
	DI.TerminationDate = CONVERT(VARCHAR(20),ME.RetirementDate,101),
	DI.EmployeeBasicLIFECoverage =
		CASE
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate = CONVERT(VARCHAR(20),ME.RetirementDate,101)
	
FROM
	DataIOESO DI
	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID
		
	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberAdditionalInfo MA
		ON DI.MemberID = MA.MemberID
		AND DI.mapJobID  = MA.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID  = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
		
	LEFT JOIN DataIOMemberCoverage MC8 ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID  = MC8.mapJobID AND MC8.mapErrorCode IS NULL AND MC8.BenefitID = '8'
WHERE
	ME.EmploymentStatusCode = '0' AND MA.TerminationReason = '2'
	AND MC.BenefitID IN ('6','7,','8','9','110','111','119','151')
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') < GETDATE() AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID
	
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Retire2 Events'
--------------------------------------------------------------------------------------
UPDATE DI
SET
	DI.Event = 'R',
	DI.TerminationDate = CONVERT(VARCHAR(20),ME.RetirementDate,101),
	DI.EmployeeBasicLIFECoverage = 
		CASE 
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate = CONVERT(VARCHAR(20),ME.RetirementDate,101)
FROM
	DataIOESO DI

	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID

	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID

	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
		
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL
		AND MC8.BenefitID = '8'
WHERE
	ME.EmploymentStatusCode = '3' AND ME.ClassCode = '85032'
	AND MC.BenefitID IN ('6','7,','8','9','110','111','119','151')
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') < GETDATE() AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update Retire3 Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'R',
	DI.TerminationDate = CONVERT(VARCHAR(20),ME.RetirementDate,101),
	-- PK 22/Jan/2015 Modified Retire3 event to Cast ChoiceAmt1 as a Decimal rather than an Int
	DI.EmployeeBasicLIFECoverage = 
		ROUND((CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)) - CAST(MC105.ChoiceAmt1 AS DECIMAL(10,0))),0),
	DI.EmployeeBasicLIFELossofCoverageDate = CONVERT(VARCHAR(20),ME.RetirementDate,101)
FROM
	DataIOESO DI

	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID

	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID  = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  

	INNER JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL
		AND MC8.BenefitID='8'
		AND ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
		
	INNER JOIN DataIOMemberCoverage MC105
		ON DI.MemberID = MC105.MemberID
		AND ME.mapJobID  = MC105.mapJobID
		AND MC105.mapErrorCode IS NULL
		AND MC105.BenefitID='105'
		AND ISNULL(MC105.CoverageEndDate,'1/1/9999') > GETDATE()
WHERE
	ME.EmploymentStatusCode = '3'
	AND ME.ClassCode != '85032'
	AND CAST(ISNULL(MC105.ChoiceAmt1,0) AS DECIMAL(16,2)) < CAST(ISNULL(MC8.ChoiceAmt1,0) AS DECIMAL(16,2))
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') < GETDATE()
	AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update I1 Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'I',
	DI.TerminationDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','7,','8','9','110','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicLIFECoverage = 
		CASE
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','7,','8','9','110','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID)
FROM
	DataIOESO DI
	
	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID
		
	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
	
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL AND MC8.BenefitID = '8'
WHERE
	ME.EmploymentStatusCode = '1'
	AND ME.ClassCode = '85032'
	AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') <= GETDATE()
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update I2 Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'I',
	DI.TerminationDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','8','9','119')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicLIFECoverage =
		CASE
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','8','9','119')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID)
FROM
	DataIOESO DI

	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID
		
	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
	
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL
		AND MC8.BenefitID = '8'
WHERE
	ME.EmploymentStatusCode = '1' 
	AND ME.ClassCode = '84746' 
	AND ARC.MiscField13 = 'Active'
	AND MC.BenefitID IN ('6','8','9','119')
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') <= GETDATE()
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE()) 
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE()) 
	AND DI.mapJobID = @intJobID
	
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update I3 Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'I',
	DI.TerminationDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','7,','8','9','110','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicLIFECoverage =
		CASE
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') < GETDATE()
			THEN ROUND(CAST(MC8.ChoiceAmt1 AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('6','7,','8','9','110','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID)
FROM
	DataIOESO DI
	
	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID

	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
	
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL
		AND MC8.BenefitID = '8'
WHERE
	ME.EmploymentStatusCode = '1'
	AND ME.ClassCode NOT IN ('85032','84746')
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') <= GETDATE()
	AND ARC.MiscField13 = 'Active'
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID
	
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------
 
/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update V Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'V',
	DI.TerminationDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('9','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicLIFECoverage = NULL,
	DI.EmployeeBasicLIFELossofCoverageDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageEndDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('9','111','119','151')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID)
FROM
	DataIOESO DI
	
	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID
	
	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID

	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID  = MC.mapJobID
		AND MC.mapErrorCode IS NULL
		AND MC.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
WHERE
	ME.EmploymentStatusCode = '1'
	AND ME.ClassCode != '85032'
	AND MC.BenefitID IN ('9','111','119','151')
	AND ARC.MiscField13 = 'Active'
	AND MC.ElectionTypeCode IN ('23','105')
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') <= GETDATE()
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID

--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

/************************************************************************************/
--------------------------------------------------------------------------------------
SET @varLogMsg = 'Update S Events'
--------------------------------------------------------------------------------------

UPDATE DI
SET
	DI.Event = 'S',
	DI.TerminationDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageChangeDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('8','9','119')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicLIFECoverage = 
		CASE
			WHEN ISNULL(MC8.CoverageEndDate,'1/1/9999') >= GETDATE()
			THEN ROUND(CAST(ARC.EmployeeBasicLIFECoverage - ROUND(MC8.ChoiceAmt1,0) AS DECIMAL(10,0)),0)
        ELSE NULL
        END,
	DI.EmployeeBasicLIFELossofCoverageDate =
		(SELECT CONVERT(VARCHAR(20),MAX(CoverageChangeDate),101)
			FROM DataIOMemberCoverage
			WHERE BenefitID IN ('8','9','119')
			AND MemberID = DI.MemberID AND mapJobID = DI.mapJobID GROUP BY MemberID),
	DI.EmployeeBasicADDCoverage = 
		CAST(ROUND(ARC.EmployeeBasicADDCoverage,0) AS DECIMAL(10,0)) - CAST(ROUND(MC6.ChoiceAmt1,0) AS DECIMAL(10,0))
FROM
	DataIOESO DI

	INNER JOIN ArchiveDataIOESO ARC
		ON DI.MemberID = ARC.MemberID
		AND DI.mapJobID = ARC.mapJobID
		
	INNER JOIN DataIOMember ME
		ON DI.MemberID = ME.MemberID
		AND DI.mapJobID  = ME.mapJobID
		
	INNER JOIN DataIOMemberCoverage MC
		ON DI.MemberID = MC.MemberID
		AND DI.mapJobID  = MC.mapJobID
		AND MC.mapErrorCode IS NULL 
		AND MC.BenefitID = '8'
		
	LEFT JOIN DataIOMemberCoverage MC6
		ON DI.MemberID = MC6.MemberID
		AND DI.mapJobID = MC6.mapJobID
		AND MC6.mapErrorCode IS NULL 
		AND MC6.BenefitID = '6'
		AND CAST(ISNULL(MC6.ChoiceAmt1,0) AS DECIMAL(10,0)) < CAST(ISNULL(ARC.EmployeeBasicADDCoverage,0) AS DECIMAL(10,0))
		AND MC6.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
		
	LEFT JOIN DataIOMemberCoverage MC8
		ON DI.MemberID = MC8.MemberID
		AND DI.mapJobID = MC8.mapJobID
		AND MC8.mapErrorCode IS NULL
		AND MC8.BenefitID = '8'
		AND CAST(ISNULL(MC8.ChoiceAmt1,0) AS DECIMAL(10,0)) < CAST(ISNULL(ARC.EmployeeBasicLIFECoverage,0) AS DECIMAL(10,0))
		AND MC8.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
		
	LEFT JOIN DataIOMemberCoverage MC9
		ON DI.MemberID = MC9.MemberID
		AND DI.mapJobID = MC9.mapJobID
		AND MC9.mapErrorCode IS NULL
		AND MC9.BenefitID = '9'
		AND CAST(ISNULL(MC9.ChoiceAmt1,0) AS DECIMAL(10,0)) < CAST(ISNULL(ARC.MiscField3,0) AS DECIMAL(10,0))
		AND MC9.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
		
	LEFT JOIN DataIOMemberCoverage MC119
		ON DI.MemberID = MC119.MemberID
		AND DI.mapJobID = MC119.mapJobID
		AND MC119.mapErrorCode IS NULL
		AND MC119.BenefitID = '119'
		AND CAST(ISNULL(MC119.ChoiceAmt1,0) AS DECIMAL(10,0)) < CAST(ISNULL(ARC.MiscField2,0) AS DECIMAL(10,0))
		AND MC119.ElectionTypeCode NOT IN (Select ElectionTypeCode from @ExclusionList)  
WHERE
	ME.EmploymentStatusCode = '1'
	AND ME.ClassCode NOT IN ('85032','84746')
	AND ARC.MiscField13 = 'Active'
	AND MC.BenefitID IN ('6','8','9','119')
	AND (MC6.MemberID IS NOT NULL OR MC8.MemberID IS NOT NULL OR MC9.MemberID IS NOT NULL OR MC119.MemberID IS NOT NULL)
	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,@CoverageEndDateDaysToInclude,GETDATE())
--	AND ISNULL(MC.CoverageEndDate,'1/1/9999') >= DATEADD(DAY,-72,GETDATE())
	AND DI.mapJobID = @intJobID
	
--------------------------------------------------------------------------------------
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
--------------------------------------------------------------------------------------

END TRY

BEGIN CATCH

    --Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 
	'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar)
		+ ';Error Message is: ' + ERROR_MESSAGE() 
		+ ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0
	RAISERROR(@varMessage, 16, 1)
END CATCH

go
dba.stagetodbo
go
