Create Procedure STAGE.sp_TCS_JobLogic_Norton_P01_Payroll
	(
		@intClientID    as int,
		@intJobID      as int,
		@intSystemID  as int,
		@intJobRunLogID  as int,
		@intTestMode    as int,
		@intAuditMode    as int,
		@intTrackChanges as int)      

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Norton P01

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges
Returns :	None

Authors :	Sean Macklin	20-Oct-2013

History :

Notes :
*******************************************************************/
Declare @varMessage VarChar(255)
Declare @varSPName VarChar(50)

Declare @varStoredProc VarChar(200)
Declare @varLogMsg  VarChar(500)
Declare @nDetailRecordCount Int
Declare @vcRegValue VarChar(255)

Declare @dtePayrollBeginDate DateTime
Declare @dtePayrollEndDate DateTime
Declare @dteRunDate DateTime 
declare @FullyInsuredPolicyID varchar(255)
declare @FullyInsuredStartDate datetime

/*    
	Declare @intClientID  int    
	Declare @intJobID   int    
	Declare @intJobRunLogID  int    
	Declare @intTestMode  int    
	Declare @intAuditMode  int    
	Declare @intTrackChanges int    
	   
	Set  @intClientID  = 22056
	Set  @intJobID    = 3155
	Set  @intJobRunLogID  = -1
	Set  @intTestMode   = 1
	Set  @intAuditMode  = 0
	Set  @intTrackChanges = 0
*/    

Begin Try

Set @varStoredProc = OBJECT_NAME(@@PROCID)   

/******************************************************************
Set Run Date
*******************************************************************/
Set @varLogMsg = 'Set Run Date'

Exec sp_mapGetDBRegValue @intClientID,
						@intJobID,
						'JobRunDate',
						@vcRegValue Output

If (@vcRegValue is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @dteRunDate = Cast (Convert (VarChar,getdate(),112) As DateTime)
End
Else
Begin
	Set @dteRunDate = Cast (@vcRegValue As DateTime)                   
End

Select	@dtePayrollBeginDate = dateadd (Day, -15, @dteRunDate),
		@dtePayrollEndDate = dateadd (Day, -2, @dteRunDate) + '23:59:59'

Set @vcRegValue = Null

Select @varLogMsg= @varLogMsg + ' ' + Convert (VarChar,@dtePayrollBeginDate, 120) + ' - ' + Convert (VarChar,@dtePayrollEndDate, 120)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                             

/******************************************************************            
  Set FullyInsuredPolicyID 
*******************************************************************/            
SET @varLogMsg = 'Set FullyInsuredPolicyID'            
            
EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'FullyInsuredPolicyID', @vcRegValue OUTPUT            
            
IF (@vcRegValue IS NULL)
BEGIN            
 SET @FullyInsuredPolicyID = '00000000'          
END            
ELSE            
BEGIN            
 SET @FullyInsuredPolicyID = @vcRegValue
END        

select @varLogMsg = @varLogMsg + convert(varchar(10),' = ') + @FullyInsuredPolicyID
            
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            

/******************************************************************
Set Fully Insured Start Date
*******************************************************************/
Set @varLogMsg = 'Set Fully Insured Start Date'

Exec sp_mapGetDBRegValue @intClientID,
						@intJobID,
						'FullyInsuredDisabilityStartDate',
						@vcRegValue Output

If (@vcRegValue is Null or IsDate(@vcRegValue) = 0)
Begin
	Set @FullyInsuredStartDate = '20190101'
End
Else
Begin
	Set @FullyInsuredStartDate = Cast (@vcRegValue As DateTime)                   
End

Set @vcRegValue = Null

Select @varLogMsg= @varLogMsg + ' ' + Convert (VarChar,@FullyInsuredStartDate, 120) 

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                             
            
	  
DECLARE @AttributeIDsXML AS XML    
    
SET @AttributeIDsXML = CAST('<root><x>' + REPLACE(@FullyInsuredPolicyID,',','</x><x>') + '</x></root>' AS XML) ;    
    
create table #FullyInsuredPolicyIDs    
( PlanID  varchar(20) )    
    
insert into #FullyInsuredPolicyIDs    
SELECT root.x.value('.', 'varchar(20)') AS PlanID    
FROM @AttributeIDsXML.nodes('(/root/x)') as root(x)    


/******************************************************************    
  Header Record Mapping    
*******************************************************************/    
Set @varLogMsg = 'Header Record Mapping'     
  
Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4)
Select Distinct
	@intJobID,											-- mapJobID
	@intJobRunLogID,									-- mapJobRunLogID
	0,													-- mapDirectionFlag
	@intSystemID,										-- mapSystemID
	@intClientID,										-- mapClientID
	'H',												-- mapRecordType
	Null,												-- mapActionCode
	Null,												-- mapErrorCode
	'H',												-- KeyField1
	'H',												-- KeyField2
	'H',												-- KeyField3
	'H',												-- RecordType
	Convert (VarChar(8),@dteRunDate, 112),				-- Create Date
	Convert (VarChar(8),@dtePayrollBeginDate, 112),		-- Reporting Begin Date
	Convert (VarChar(8),@dtePayrollEndDate , 112)		-- Reporting End Date

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     
  
/******************************************************************    
  Detail Record Mapping    
*******************************************************************/    
     
Set @varLogMsg = 'Detail Record Mapping'     
    
Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9)
Select 
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'D',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode
	CL.MemberID,									-- KeyField1
	CL.ClaimID,										-- KeyField2
	CL.ClaimID,										-- KeyField3
	RTrim (IsNull (TCSInd.EmployeeID,ICI.EmployeeId)),		-- EMPLOYEE
	Convert (VarChar(8), DisabilityBeginDate, 112),	-- BEN-START-DATE
	case
		when fi.PlanID is not null
			then '075'
		else
		Case IP.EligibilityGroupLabelCode
			When '001' Then '065'
			When '002' Then '075'
			When '003' Then '100'
			When '004' Then '100'
		end
	End,											-- BEN-RATE
	sum(CP.ClaimPaymentAmount),							-- PYMT-GROSS-AMT
	CP.PaymentPeriodBeginDate,						-- PYMT-FROM-DATE
	CP.PaymentPeriodEndDate,						--PYMT-TO-DATE
	Convert (VarChar(8), DateAdd(Day,1,IsNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 112),	-- BEN-EFFECT-DATE
	Convert (VarChar(8),@dtePayrollEndDate , 112),	-- EFFECT-DATE
	Right (MEM.SSN,4)								-- Last 4 of SSN
From DataIOClaim CL
	INNER JOIN DataIOIndividualAgreement IA
		ON CL.ClaimID = IA.ClaimID
		AND CL.mapJobID = IA.mapJobID
Inner Join DataIOIndividualPlan IP
	On IP.ClaimID = CL.ClaimID
	And IP.mapJobID = CL.mapJobID
Inner Join DataIOClaimantInfo CI    
	On	CL.ClaimID = CI.ClaimID
	And	CL.mapJobID = CI.mapJobID
	And	CL.mapDirectionFlag = CI.mapDirectionFlag    
Inner Join DataIOMember MEM
	On	CL.MemberID = MEM.MemberID
	And	CL.mapJobID = MEM.mapJobID
	And	CL.mapDirectionFlag = MEM.mapDirectionFlag
Left Outer Join DataIOTCSDemo TCSInd   
	On	Replace (MEM.SSN,'-','') = TCSInd.EmployeeTaxPayerID   
	And CL.mapJobID = TCSInd.mapJobID
Inner Join DataIOInsuredClaimInfo ICI
	On ICI.mapJobId = CL.mapJobId
	And ICI.ClaimId = CL.ClaimId
	And	ICI.mapDirectionFlag = CL.mapDirectionFlag
Inner Join DataIOSTDClaimCoverage STD
	On	CL.ClaimID = STD.ClaimID
	And	STD.mapJobID = @intJobID 
Inner Join DataIOClaimStatus CS
	On	CS.ClaimID = CL.ClaimID
	And	CS.mapJobID = CL.mapJobId
Inner Join (
Select 
	CP.ClaimId,
	sum (CPD.ComponentAmount) As ClaimPaymentAmount,
	Convert (VarChar(8), Min (CP.PaymentPeriodBeginDate), 112) As PaymentPeriodBeginDate,
	Convert (VarChar(8), Max (CP.PaymentPeriodEndDate), 112) As PaymentPeriodEndDate
From DataIOClaimPayment CP
 INNER JOIN  DataIOClaimPaymentDetail CPD                      
  ON  CPD.ClaimID = CP.ClaimID  
	AND CPD.mapJobID = CP.mapJobID     
	and CPD.ClaimPaymentID = CP.ClaimPaymentID                    
	and CPD.ComponentAmount is not null
	and CPD.ComponentCode not in ( 'OVPR')
  INNER JOIN basComponentRefTable COMPRef                          
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                       
	--and CompRef.ComponentCategoryCode not in ('OFF')
	inner join DataIOClaimPaymentStatus CPS
		on CP.ClaimID = CPS.ClaimID
			and CP.ClaimPaymentID = CPS.ClaimPaymentID
			and CP.mapJobID = CPS.mapJobID
			and CPS.ClaimPaymentStatusCode not IN ('SCOM','FCOM')
			and cps.PaymentStatusRecordCreateTimestamp = (select max(cps2.PaymentStatusRecordCreateTimestamp)
															from DataIOClaimPaymentStatus cps2
															where cps.claimid = cps2.claimid
																and cps.mapjobid = cps2.mapjobid
																and cps.claimpaymentid = cps2.claimpaymentid
																and cps2.PaymentStatusRecordCreateTimestamp < @dteRunDate
																and cps2.claimpaymentstatuscode not in ('SCOM','FCOM'))
Where
		CP.mapJobID = @intJobID
	And	CP.ClaimPaymentRecordCreateTimeStamp BETWEEN @dtePayrollBeginDate AND @dtePayrollEndDate
	and @dteRunDate between CP.BeginRowDate and CP.EndRowDate
	And	CP.mapErrorCode Is Null
	And CP.PaymentTypeCode	<> 'RIS'
 And CP.PaymentTypeCode In ('RGR','SPE')
Group By CP.ClaimId) CP
	On Cp.ClaimID = CL.ClaimId  
left join #FullyInsuredPolicyIDs fi
	on fi.PlanID = IA.PolicyID               
Where	CL.mapJobID = @intJobID
	And	CL.mapErrorCode Is Null
	And CP.ClaimPaymentAmount > 0
	and ((fi.PlanID is not null and CI.DisabilityBeginDate >= @FullyInsuredStartDate)
		or fi.PlanID is null)
group by	CL.MemberID,	
	CL.ClaimID,				
	CL.ClaimID,				
	IsNull (TCSInd.EmployeeID,ICI.EmployeeId),		
	DisabilityBeginDate,
	fi.PlanID,	
	IP.EligibilityGroupLabelCode,
	CP.PaymentPeriodBeginDate,	
	CP.PaymentPeriodEndDate,	
	IsNull(STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate),
	MEM.SSN



	
Set @nDetailRecordCount=@@ROWCOUNT

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************
  Trailer Record Mapping
*******************************************************************/
Set @varLogMsg = 'Trailer Record Mapping'

Insert Into DataIOGeneric (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2)
Select Distinct
	@intJobID,										-- mapJobID
	@intJobRunLogID,								-- mapJobRunLogID
	0,												-- mapDirectionFlag
	@intSystemID,									-- mapSystemID
	@intClientID,									-- mapClientID
	'T',											-- mapRecordType
	NULL,											-- mapActionCode
	NULL,											-- mapErrorCode
	'T',											-- KeyField1
	'T',											-- KeyField2
	'T',											-- KeyField3
	'T',											-- RecordType
	REPLACE(STR(@nDetailRecordCount, 8), ' ', '0')	-- Number of Records

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

End Try

Begin Catch
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as VarChar)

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
