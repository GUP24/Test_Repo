create procedure stage.sp_CustomTrackChange_BenefitFocus_Outbound_iMax_EOI
(
 @intClientID  as int,
 @intJobID   as int,
 @intJobRunLogID  as int,
 @intTestMode  as int,
 @intAuditMode  as int,
 @intTrackChanges as int
)

AS

/******************************************************************
Purpose : Job Logic for EOI iMax Outbound XML feed

Returns :

Authors : Richard W Collins.     QC #201977    11/5/2015

Notes:

--EXEC DBA.STAGETODBO

*******************************************************************/

DECLARE @varLogMsg   varchar(500)
DECLARE @vcRegValue   varchar(255)
DECLARE @varSPName   varchar(200)
DECLARE @varMessage   varchar(200)

DECLARE @variMaxFileVersion varchar(10)
DECLARE @variMaxReceiverID varchar(20)
DECLARE @variMaxSenderID varchar(20)
DECLARE @variMaxUsageInd varchar(20)

DECLARE @intDirectionFlag int = 0
DECLARE @intSystemID  int = 0
DECLARE @intSenderID  int = 1

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 30012
 SET  @intJobID   = 4230
 SET  @intJobRunLogID = -1
 SET  @intTestMode  = 0
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY
SET @varSPName = object_name(@@procid)



/******************************************************************
   Get Registry Values
*******************************************************************/
SET @varLogMsg = 'Get Registry Values'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'iMax_FileVersion',
       @vcRegValue OUTPUT

SET @variMaxFileVersion = @vcRegValue

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
     'iMax_ReceiverID',
       @vcRegValue OUTPUT

SET @variMaxReceiverID = @vcRegValue

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'iMax_SenderID',
       @vcRegValue OUTPUT
SET @variMaxSenderID = @vcRegValue

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'iMax_UsageInd',
       @vcRegValue OUTPUT

SET @variMaxUsageInd = @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg




/******************************************************************
  Only include Members with a benefit change
*******************************************************************/
SET @varLogMsg = 'Set ActionCode = U (UPDATE) for Members with a Benefit Record that changed'

-- Mark Member Records which should be on file
-- due to changed benefit records

UPDATE mem
SET mapActionCode = 'U'
FROM DataIOGenericiMax Mem
WHERE Mem.mapJobID = @intJobID
AND Mem.mapRecordType = 'Mem'
--AND  ISNULL(Mem.mapErrorCode,'') = '12'
--AND Mem.mapActionCode IS NOT NULL
AND KeyField1 in 
(
-- Changes in Benefit
	SELECT KeyField1
	FROM DataIOGenericiMax Ben
	WHERE Ben.mapJobID = Mem.mapJobID
	AND Ben.mapRecordType = 'Ben'
	AND Ben.mapErrorCode IS NULL
	AND Ben.mapActionCode IS NOT NULL
)
Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Only include Contracts with a Member change (Updated Member Record mapActionCode = 'U')
*******************************************************************/
SET @varLogMsg = 'Set ActionCode = U (UPDATE) for Contracts with a Member Record that changed'

UPDATE Con
SET  mapActionCode = 'U'
FROM DataIOGenericiMax Con
WHERE Con.mapJobID = @intJobID 
AND Con.mapRecordType = 'Con'
--AND Con.mapErrorCode IS NULL
--AND Con.mapActionCode IS NULL
AND KeyField3 in
(
-- Changes in Member Record due to Benefit Changes
	SELECT KeyField2
	FROM DataIOGenericiMax Mem
	WHERE Mem.mapJobID = Con.mapJobID 
	AND Mem.mapRecordType = 'Mem'
	AND Mem.mapErrorCode IS NULL
	AND Mem.mapActionCode IS NOT NULL
)

Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/*


UPDATE ME
SET mapErrorCode = null
FROM DataIOGenericiMax ME
INNER JOIN DataIOiMaxBenefit BF
ON ME.KeyField1 = BF.MemberId
AND ME.mapJobID = BF.mapJobID
AND ME.mapRecordType = 'Mem'
WHERE ME.mapJobID = @intJobID 


UPDATE ME
SET mapErrorCode = null
FROM DataIOGenericiMax ME
INNER JOIN DataIOGenericiMax BF
ON ME.KeyField1 = BF.KeyField1
AND ME.mapJobID = BF.mapJobID
AND ME.mapRecordType = 'Mem'
AND BF.mapRecordType = 'Ben'
WHERE ME.mapJobID = @intJobID 


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


SET @varLogMsg = 'Only include people with a benefit - DataIOiMaxContract'

UPDATE CON
SET mapErrorCode = null
FROM DataIOiMaxContract CON
INNER JOIN DataIOiMaxBenefit BF
ON CON.SubscriberID = BF.MemberId
AND CON.mapJobID = BF.mapJobID
WHERE CON.mapJobID = @intJobID

UPDATE CON
SET mapErrorCode = null
FROM DataIOGenericiMax CON
INNER JOIN DataIOGenericiMax BF
ON CON.KeyField3 = BF.KeyField1
AND CON.mapJobID = BF.mapJobID
AND BF.mapRecordType = 'Ben'
AND CON.mapRecordType = 'Con'


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

  */

/******************************************************************
  Error 10 - Member Records without a Benefit change
*******************************************************************/

SET @varLogMsg = 'Error 10 - Member Records without a Benefit change'

UPDATE MEM
SET mapErrorCode = '10'
FROM DataIOGenericiMax MEM
where not exists (select *
					from DataIOGenericiMax BF
					where BF.mapJobID  = MEM.mapJobID
						AND BF.KeyField1 = MEM.KeyField1
						AND BF.mapRecordType = 'Ben'
						AND BF.mapActionCode IS NOT NULL  -- CHANGE TO BENEFIT
					)
AND MEM.mapRecordType = 'Mem'
AND MEM.mapErrorCode IS NULL
AND MEM.mapActionCode IS NOT NULL  -- CHANGE TO MEMBER
and MEM.mapJobID = @intJobID


--UPDATE MEM
--SET mapErrorCode = '10'
--FROM DataIOGenericiMax MEM
--  INNER JOIN DataIOGenericiMax BF
--    ON  BF.mapJobID  = MEM.mapJobID
--    AND BF.KeyField1 = MEM.KeyField1
--    AND BF.mapRecordType = 'Ben'
--    AND MEM.mapRecordType = 'Mem'
--    AND MEM.mapErrorCode IS NULL
--    AND BF.mapActionCode IS NULL  -- NO CHANGE TO BENEFIT
--    AND MEM.mapActionCode IS NOT NULL  -- CHANGE TO MEMBER

Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
Update Coverage Amount for Groups not reporting amounts
*******************************************************************/

SET @varLogMsg = 'Update Coverage Amount for Groups not reporting amounts'

Update Benefit
	Set	Benefit.Field9 = Null, /*Case
						When Benefit.Field8 = '' Then 'APPROVED'
						Else Benefit.Field8 
					 End*/
		Benefit.Field8 = Case
							When Benefit.Field8 = '' Then 'APPROVED'
							Else Benefit.Field8 
						 End
From DataIOGenericiMax Sponsor
Inner Join DataIOGenericiMax Cont
	On	Cont.mapJobID = @intJobID
	AND Cont.KeyField1 = Sponsor.KeyField1
	AND Cont.mapRecordType = 'Con'
	AND Cont.mapErrorCode IS NULL
	AND Cont.mapActionCode IS NOT NULL
Inner Join DataIOGenericiMax Member
	On	Member.mapJobID = Sponsor.mapJobID
	AND Member.KeyField2 = Cont.KeyField3
	AND Member.mapRecordType = 'Mem'
	AND Member.mapErrorCode IS NULL
	AND Member.mapActionCode IS NOT NULL
Inner Join DataIOGenericiMax Benefit
	On	Benefit.mapJobID = Sponsor.mapJobID
	AND Benefit.KeyField1 = Member.KeyField1
	AND Benefit.mapRecordType = 'Ben'
	AND Benefit.mapErrorCode IS NULL
	AND Benefit.mapActionCode IS NOT NULL
Inner Join mapJobDataConfig CL
	On	CL.mapJobID = Sponsor.mapJobID
	And CL.Field2 = Sponsor.KeyField1 
	And CL.mapJobDataConfigDetailID = 72
	And Cl.Field5 = 0
Where
	Sponsor.mapJobID = @intJobID
	And Sponsor.mapRecordType = 'Spon'
	And Sponsor.mapErrorCode IS NULL

Set @varLogMsg    = @varLogMsg    + ' - ' + cast (@@RowCount As VarChar)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY
BEGIN CATCH
   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
    *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)
END CATCH; 

go
dba.stagetodbo
go
