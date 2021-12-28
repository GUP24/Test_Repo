Create Procedure stage.sp_CustomTrackChange_NetJets_ClaimsAndPayments (
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Larry Huse 2/21/18 - TASK0224799

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate		DateTime
	Declare	@sRunDate		VarChar(8)
	declare @ClaimReceivedStartDateString varchar(255)
	declare @ClaimReceivedStartDate datetime
	declare @SelfInsuredClaimReceivedStartDateString varchar(255)
	declare @SelfInsuredClaimReceivedStartDate datetime
	declare @FirstFileTransferDate datetime   
	declare @SelfInsuredPolicyID varchar(255)
	declare @FullyInsuredPolicyID varchar(255)

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22054
	 SET  @intJobID			= 3060
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	select @varStoredProc = object_name(@@PROCID)

	Begin Try

	
/******************************************************************            
  Set ClaimReceived Date            
*******************************************************************/            
SET @varLogMsg = 'Set Claim Received Start Date'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
       @intJobID,            
       'ClaimReceivedStartDate',            
       @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @ClaimReceivedStartDate = '20170801'         
END            
ELSE            
BEGIN            
 SET @ClaimReceivedStartDate = CONVERT(datetime, @vcRegValue)            
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@ClaimReceivedStartDate,101)    
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            
	
/******************************************************************            
  Set SelfInsuredClaimReceived Date            
*******************************************************************/            
SET @varLogMsg = 'Set Self Insured Claim Received Start Date'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
       @intJobID,            
       'SelfInsuredClaimReceivedStartDate',            
       @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @SelfInsuredClaimReceivedStartDate = '20171201'         
END            
ELSE            
BEGIN            
 SET @SelfInsuredClaimReceivedStartDate = CONVERT(datetime, @vcRegValue)            
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@SelfInsuredClaimReceivedStartDate,101)    
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

      
/******************************************************************            
  Set FirstFileTransferDate 
*******************************************************************/            
SET @varLogMsg = 'Set First File Transfer Date'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
       @intJobID,            
       'FirstFileTransferDate',            
       @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @FirstFileTransferDate = '20180401'         
END            
ELSE            
BEGIN            
 SET @FirstFileTransferDate = CONVERT(datetime, @vcRegValue)            
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + convert(varchar(50),@FirstFileTransferDate,101)    
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            

/******************************************************************            
  Set SelfInsuredPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set SelfInsuredPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
       @intJobID,            
       'SelfInsuredPolicyID',            
       @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @SelfInsuredPolicyID = '00607512'         
END            
ELSE            
BEGIN            
 SET @SelfInsuredPolicyID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @SelfInsuredPolicyID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
            

 
/******************************************************************            
  Set FullyInsuredPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set FullyInsuredPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID,            
       @intJobID,            
       'FullyInsuredPolicyID',            
       @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)            
BEGIN            
 SET @FullyInsuredPolicyID = '00424958,00425002'         
END            
ELSE            
BEGIN            
 SET @FullyInsuredPolicyID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FullyInsuredPolicyID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
        
		

DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FullyInsuredPolicyID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FullyInsuredPolicyIDs    
(    
 PlanID  varchar(20)    
)    
    
insert into #FullyInsuredPolicyIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    
    
		    

		/*************************************************************************
		Error out self insured claims received before start date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out self insured claims received before start date'

		Update DIO
			Set mapErrorCode = '95'
		From DataIOGenericEaseCentral DIO
		Where	DIO.mapJobID = @intJobID 
			And DIO.Field12 Is Not Null
			and DIO.Field3 = @SelfInsuredPolicyID
			and convert(datetime,DIO.Field15) < @SelfInsuredClaimReceivedStartDate
			

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out fully insured claims received before 1 year prior to first file transfer date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out fully insured claims received before 1 year prior to first file transfer date'

		Update DIO
			Set mapErrorCode = '90'
		From DataIOGenericEaseCentral DIO
			inner join #FullyInsuredPolicyIDs
				on DIO.Field3 = #FullyInsuredPolicyIDs.PlanID
		Where	DIO.mapJobID = @intJobID 
			And DIO.Field12 Is Not Null
			--and DIO.Field3 = @FullyInsuredPolicyID
			and convert(datetime,DIO.Field15) < dateadd(yy,-1,@FirstFileTransferDate)
			

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	End Try

	Begin Catch
	   --Get the SP Name
	   Select @varSPName = object_name(@@PROCID)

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
Go

Exec DBA.STAGETODBO
Go