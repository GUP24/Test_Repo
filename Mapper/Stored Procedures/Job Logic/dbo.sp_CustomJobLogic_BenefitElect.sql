create procedure stage.sp_CustomJobLogic_BenefitElect (
@intClientID as int,
@intJobID as int,
@intSystemID as int,
@intJobRunLogID as int,
@intTestMode as int,
@intAuditMode as int,
@intTrackChanges as int)
As Begin
/******************************************************************
Purpose :
Returns : None
Authors : Seamus Cunningham 9/22/16 - QC #206647
History :
Notes :
*******************************************************************/

Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(500)
Declare @vcRegValue varchar(255)
Declare @varSPName varchar(200)
Declare @varMessage varchar(200)
Declare @varCount Int
Declare @RunDate DateTime
Declare @sRunDate VarChar(8)
/*
DECLARE @intClientID int
DECLARE @intJobID int
DECLARE @intJobRunLogID int
DECLARE @intTestMode int
DECLARE @intAuditMode int
DECLARE @intTrackChanges int

SET @intClientID = 99999
SET @intJobID = 4714
SET @intJobRunLogID = -1
SET @intTestMode = 0
SET @intAuditMode = 0
SET @intTrackChanges = 1
*/

Select @varStoredProc = OBJECT_NAME(@@PROCID)

Begin Try
/*************************************************************************
Update Mapping for Field4
*************************************************************************/
Set @varLogMsg = 'Update Mapping for Field4'

Update DataIOGenericBenefitElect
set Field5 =
Case
When Field5 = 'E' and Field4 = 'BWL' Then 'Base Benefit - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'I' and Field4 = 'BWL' Then 'Base Benefit - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'S' and Field4 = 'BWL' Then '(Spouse)Base Benefit - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'C' and Field4 = 'BWL' Then 'Child Term Benefit - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'E' and Field4 = 'BGCI' Then 'Base Group Critical Illness Coverage - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'I' and Field4 = 'BGCI' Then 'Base Group Critical Illness Coverage - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'S' and Field4 = 'BGCI' Then '(Spouse) Base Group Critical Illness Coverage - $' + IsNull(CAST (Field6 AS varchar),'0')
When Field5 = 'E' and Field4 = 'BGAC' Then 'Group Accident Base Coverage'
When Field5 = 'I' and Field4 = 'BGAC' Then 'Group Accident Base Coverage'
When Field5 = 'S' and Field4 = 'BGAC' Then '(Spouse) Group Accident Base Coverage'
When Field5 = 'E' and Field4 = 'BGHI' Then 'Hospital Indemnity Insurance Base Coverage'
When Field5 = 'I' and Field4 = 'BGHI' Then 'Hospital Indemnity Insurance Base Coverage'
When Field5 = 'S' and Field4 = 'BGHI' Then '(Spouse) Hospital Indemnity Insurance Base Coverage'
When Field4 = 'BSTD' Then 'Sickness and Off-Job Accident Coverage - $' + IsNull(CAST (Field6 AS varchar),'0')
Else''END
Where mapClientID = @intClientID
and mapJobID = @intJobID
and mapErrorCode is Null

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
End Try

Begin Catch
--Get the SP Name
Select @varSPName = OBJECT_NAME(@@PROCID)

-- Store the Error Message in the var
Select @varMessage = ERROR_MESSAGE()

--This will Raise the Error with the SP Name :: Error Message Set Above
Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

/*************************************************************************
Log Error and Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

RAISERROR(@varMessage, 16, 1)
End Catch
End

go
dba.stagetodbo
go
