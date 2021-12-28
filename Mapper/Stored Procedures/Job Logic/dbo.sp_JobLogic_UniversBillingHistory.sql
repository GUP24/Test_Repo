Create Procedure [STAGE].[sp_JobLogic_UniversBillingHistory] (  
	@intJobID  as int)  

As Begin
  
/******************************************************************
Purpose :	This Proc will create a temp table for the Univer Billing History
Inputs  :	None
Returns :	None
Authors :	Sean Macklin	09-June-2014	QC#192538
History :
Notes :
*******************************************************************/

	Declare @intError  int
	Declare @varMessage  varchar(255)
	Declare @varSPName  varchar(50)
	Declare @varSql   varchar(8000)

	Set @varSql = 'If Exists (Select * From sys.objects Where object_id = OBJECT_ID(N''dbo.Job@intJobsID'') And type in (N''U''))
	Drop Table dbo.Job@intJobsID

	Create Table dbo.Job@intJobsID (
		[Sequence] nVarChar(10),
		[GroupNo] nVarChar(10),
		[EBCN] nVarChar(8),
		[GroupName] nVarChar(60),
		[DateBilled] nVarChar(35),
		[DateDue] nVarChar(35),
		[DatePaid] nVarChar(35),
		[ExpectedPremium] nVarChar(35),
		[ReceivedPremium] nVarChar(35))'

	Set @varSql = Replace (@varSQL, '@intJobsID', Convert (varchar, @intJobID))
	Exec (@varSql)



	If @@ERROR != 0   
	Begin
		Goto ERRORHANDLER  
	End

	Return

	ERRORHANDLER:
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	

	 -- Store the Error Message in the var
	 Select @varMessage = 'Error There was a problem retrieving the data'

	 --This will Raise the Error with the SP Name :: Error Message Set Above
	 Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')
	 RaisError (@varMessage, 16, 1)

Return
End