create procedure stage.sp_DataIO_Move_DW_to_DataIO_Resurrection_V01
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )
AS

/*************************************************************************
Purpose :	This Proc will populate the DataIOVwbBilling table for the
			Resurrection V01

Table(s):	DataIOVwbBilling		
   			
Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :   None

Authors :	Jeremy Gannaway		01/08/2012		QC# 136134

History:    Jeremy Gannaway		01/09/2012		QC# 136134
			-Added code to populate EEID
			
			Jeremy Gannaway		03/06/2012		QC# 136134
			-Added code to get unique OwnerName when there
			are different names for the same person

Notes:

DECLARE @intClientID		int
DECLARE @intJobID			int
DECLARE @intSystemID		int
DECLARE @intDirectionFlag	int

SET @intClientID		= 50020
SET @intJobID			= 1861
SET @intSystemID		= 3
SET @intDirectionFlag	= 1

EXEC sp_DataIO_Move_DW_to_DataIO_Resurrection_V01	@intClientID,
													@intJobID,
													@intSystemID,
													@intDirectionFlag

*************************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

/*************************************************************************
  Get JobRunLogID
*************************************************************************/

SET  @varSPName = 'sp_DataIO_Move_DW_to_DataIO_Resurrection_V01'

EXEC	sp_mapGetDBRegValue @intClientID,
							@intJobID,
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue
SET		@vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
  Insert Unique Values at SSN -> Product Level
*************************************************************************/

SET  @varLogMsg = 'Insert Unique Values at SSN -> Product Level'

INSERT INTO DataIOVwbBilling (
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	,GroupID
	,SSN
	,ProductID)
SELECT DISTINCT
	 @intJobID
	,@intJobRunLogID
	,@intDirectionFlag
	,@intSystemID
	,@intClientID
	,NULL
	,NULL
	,0
	,GroupID
	,SSN
	,ProductID
FROM dwCoverage DW
	INNER JOIN mapDWEmployers E
		ON E.dwSrcGroupID = DW.GroupID
		AND E.mapClientID = @intClientID
	INNER JOIN mapDWProducts P
		ON P.BenefitID = DW.ProductID
		AND P.mapJobID = @intJobID

UPDATE VWB
SET BillDivisionEmployeeIdentifer = DW.BillDivisionEmployeeIdentifer,
	OwnerFirstName = CASE
		WHEN RTRIM(DW.OwnerName) = '' THEN ''
		ELSE LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))
	 END,
	OwnerLastName = CASE
		WHEN RTRIM(DW.OwnerName) = '' THEN ''
		ELSE RTRIM(REPLACE(DW.OwnerName, RTRIM(', ' + LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))), ''))
	 END
FROM DataIOVWBBilling VWB
	INNER JOIN dwCoverage DW
		ON VWB.GroupID = DW.GroupID
		AND VWB.SSN = DW.SSN
		And DW.BillDivisionEmployeeIdentifer = (Select Top 1 DW2.BillDivisionEmployeeIdentifer
												From dwCoverage DW2
												Where	VWB.GroupID = DW2.GroupID
													AND VWB.SSN = DW2.SSN
												Order By
													Case When DW2.BillDivisionEmployeeIdentifer = DW2.SSN Then 1 Else 0 End,
													DW2.BillDivisionEmployeeIdentifer Desc)
WHERE VWB.mapJobId = @intJobID

-- Get Unique Names
UPDATE VWB
SET OwnerFirstName = CASE
		WHEN RTRIM(DW.OwnerName) = '' THEN ''
		ELSE LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))
	 END,
	OwnerLastName = CASE
		WHEN RTRIM(DW.OwnerName) = '' THEN ''
		ELSE RTRIM(REPLACE(DW.OwnerName, RTRIM(', ' + LTRIM(RIGHT(DW.OwnerName, LEN(DW.OwnerName) - CHARINDEX(',',DW.OwnerName)))), ''))
	 END
FROM DataIOVWBBilling VWB
	INNER JOIN
		(SELECT MIN(Names1.OwnerName) as OwnerName, Names1.SSN
		FROM
			(SELECT DISTINCT dw.OwnerName, dw.SSN
			FROM dwCoverage dw
			INNER JOIN mapDWEmployers E
					ON E.dwSrcGroupID = DW.GroupID
					AND E.mapClientID = @intClientID) Names1
		GROUP BY SSN
		HAVING COUNT(*) > 1) DW
		ON VWB.SSN = DW.SSN
WHERE VWB.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

/*************************************************************************
 Calculate Total Premium For Active Policies
*************************************************************************/

SET  @varLogMsg = 'Calculate Total Premium For Active Policies'

UPDATE VWB
SET TotalBillPremiumAmount = APREM.BillPremiumAmount,
	TotalMonthlyPremiumAmount = APREM.MonthlyPremiumAmount,
	TotalAnnualPremiumAmount = APREM.AnnualPremiumAmount
FROM DataIOVWBBilling VWB
	INNER JOIN
		(	SELECT SSN,
				   ProductID,
				   ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
				   ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
				   ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount
			FROM dwCoverage DW
				INNER JOIN mapDWEmployers DWE
					ON DW.GroupID = DWE.dwSrcGroupID
					AND DWE.mapClientID = @intClientID
			WHERE ChangeCode NOT IN ('D','W','T')
			GROUP BY SSN, ProductID) APREM		
		ON APREM.SSN = VWB.SSN
		AND APREM.ProductID = VWB.ProductID
WHERE VWB.mapJobID = @intJobID

IF @@ERROR != 0
 BEGIN
  SET @intError = 1
  GOTO ERRORHANDLER
 END

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

RETURN

ERRORHANDLER:
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
