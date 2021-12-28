create procedure stage.sp_CustomJobLogic_GBOPHB_S01
(
@intClientID as int,
@intJobID as int,
@intSystemID as int,
@intJobRunLogID as int,
@intTestMode as int,
@intAuditMode as int,
@intTrackChanges as int
)

As

/******************************************************************
Purpose :
Update Field4,Field26, Field29, Field32 Amount for USM S01 (Job 2404)

Returns : None

Authors : Gaye Finn 08/01/2012

History:


Notes:

*******************************************************************/


Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)

Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key varchar(30)
Declare @DetailRecords int
DECLARE @iRowCount INT
/*
DECLARE @intClientID int
DECLARE @intJobID int
DECLARE @intJobRunLogID int
DECLARE @intTestMode int
DECLARE @intAuditMode int
DECLARE @intTrackChanges int

SET @intClientID = 7024
SET @intJobID = 2404
SET @intJobRunLogID = -1
SET @intTestMode = 0
SET @intAuditMode = 0
SET @intTrackChanges = 1
*/


BEGIN TRY

SET @varStoredProc = 'sp_CustomJobLogic_GBOPHB_S01'


/*************************************************************************
BEGIN: Registry Key: AE
*************************************************************************/
DECLARE @vcRegValue VARCHAR(255)
DECLARE @strEvent CHAR(1) ='O'

EXEC sp_mapGetDBRegValue @intClientID,
@intJobID,
'AE',
@vcRegValue OUTPUT

IF ISNULL(@vcRegValue,0)=1
BEGIN
SET @strEvent='A'
END






--Update Fields

SET @varLogMsg = 'Update Fields to new Amount and update Event'

UPDATE
DataIOGenericBSwift
SET
Field4 = @strEvent,
Field26 = CAST(Field25 AS DECIMAL(18,0)) - CAST(Field24 AS DECIMAL(18,0)),
Field29 = CAST(Field28 AS DECIMAL(18,0)) - CAST(Field27 AS DECIMAL(18,0)),
Field32 = CAST(Field31 AS DECIMAL(18,0)) - CAST(Field30 AS DECIMAL(18,0))
FROM
DataIOGenericBSwift

WHERE
MapJobID = @intJobID

SET @iRowCount = @@ROWCOUNT
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



END TRY

BEGIN CATCH




--Get the SP Name
Select @varSPName = OBJECT_NAME(@@PROCID)

-- Store the Error Message in the var
SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

--This will Raise the Error with the SP Name :: Error Message Set Above
SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

/*************************************************************************
Log Error and Conclude Job Logging to mapDataProcessorMonitor *************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0


RAISERROR(@varMessage, 16, 1)

END CATCH

go
dba.stagetodbo
go
