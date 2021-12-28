Create Procedure [stage].[sp_JobLogic_VB_Milliken_Weekly] (
	@intClientID	int,
	@intJobID		int)

As Begin

/******************************************************************
Purpose:	This Proc will create the Milliken VB File

Inputs: mapClientID
		mapJobID

Returns : None

Authors : Sean Macklin 13-Jan-2014

History : Gopala	6-July-2018	Added Divisions for GCI and GACC

Notes :

Declare @intClientID int
Declare @intJobID int

Set @intClientID = 30002
Set @intJobID = 1614

Exec sp_JobLogic_VB_Milliken @intClientID, @intJobID

*******************************************************************/

Declare @intError int
Declare @varMessage varchar(2000)
Declare @varSPName varchar(100)
Declare @varLogMsg varchar(255)

Declare @intJobRunLogID int
Declare @vcRegValue varchar(255)

Set NoCount On

Begin Try

Set @varSPName = 'sp_JobLogic_VB_Milliken_Weekly'

/*************************************************************************
Get CurrentJobRunLogID
*************************************************************************/
Set @varLogMsg = 'Get CurrentJobRunLogID'

Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT

Set @intJobRunLogID = @vcRegValue

Set @varLogMsg = @varLogMsg + ' ' + Cast (@intJobRunLogID As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
Move Records to History
*************************************************************************/
Set @varLogMsg = 'Move Records to History'

Insert Into carMillikenVBBillingReportHistory(
	mapJobID,
	mapJobRunLogID,
	mapDataChangeDate,
	Recordtype,
	EmployeeID,
	TransactionCode,
	DeductionAmount,
	MaxCode,
	AdditionalAmount,
	InsuredAmt,
	Product,
	Division,
	LatestRecord)	
Select Distinct
	D.mapJobID,
	@intJobRunLogID,
	D.mapDataChangeDate,
	D.Recordtype,
	D.EmployeeID,
	D.TransactionCode,
	D.DeductionAmount,
	D.MaxCode,
	D.AdditionalAmount,
	D.InsuredAmt,
	Product,
	Division,
	Case When D.mapDataChangeDate = (Select Max (D2.mapDataChangeDate)
							   From carMillikenVBBillingReport D2
							   Where	D2.mapJobID = D.mapJobID
								And		D2.EmployeeID = D.EmployeeID
								And		D2.Product = D.Product) Then 1
	Else 0
	End
From carMillikenVBBillingReport D
Where D.mapJobID = @intJobID
	And Division  NOT In ('3001','3201','E0195289','E0741645')

Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
Purge Current File
*************************************************************************/
Set @varLogMsg = 'Purge Current File'

Delete
From carMillikenVBBillingReport
Where mapJobID = @intJobID
	And Division  NOT In ('3001','3201','E0195289','E0741645')

Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

End Try

Begin Catch
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

-- Store the Error Message in the var
Set @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER() as varchar)
Set @varMessage = @varMessage + ';Error Message is: ' + ERROR_MESSAGE()
Set @varMessage = @varMessage + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

--This will Raise the Error with the SP Name :: Error Message Set Above
Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

/*************************************************************************
Log Error and Conclude Job Logging to mapDataProcessorMonitor
*************************************************************************/
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

RaisError(@varMessage, 16, 1)
End Catch

End

GO

EXEC DBA.StageToDBO

GO