create PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_KellyServices
       (    
        @intClientID  int,    
        @intJobID    int,    
        @intSystemID  int,    
        @intDirectionFlag int    
       )    
    
    
AS BEGIN    
    
    
/******************************************************************    
Purpose : This Proc will populate the DataIO table(s) for Kelly Services STD Payroll file
    
Table(s):	DataIOMember  
			DataIOClaim  
			DataIOClaimPayment  
			DataIOClaimantInfo  
			DataIOClaimPaymentDetail  
			DataIOIndividualAgreement  
			DataIOIndividualPlan
			DataIOInsuredClaimInfo  
			DataIOSTDClaimCoverage  
			DataIOClaimStatus  
			DataIOPolicyDivision  
			dwMapRecord8  
         
Inputs  :	mapClientID    
			mapJobID    
			mapSystemID    
			mapJobRunLogID    
			mapDirectionFlag    
      
Returns :   None    
    
Authors :	Larry Huse 12/13/19
    
History:     
    
Notes:    
    
*******************************************************************/    
    
DECLARE @intError   int    
DECLARE @varMessage   varchar(2000)    
DECLARE @varSPName   varchar(100)    
DECLARE @varLogMsg   varchar(255)  
  
DECLARE @intJobRunLogID  int  
DECLARE @vcRegValue   varchar(255)  
DECLARE @intPayFrequency  int  
DECLARE @dtPayStart    datetime  
DECLARE @dtPayEnd    datetime  
DECLARE @runDate	  datetime
Declare @CustomerIdentifier Int
declare @BasRunDate datetime
  declare @WeeklyRun bit       

/******************************************************************  
  Get JobRunLogID  
*******************************************************************/  
  
SET  @varSPName = object_name(@@procid)   
  
EXEC sp_mapGetDBRegValue @intClientID,   
       @intJobID,   
       'CurrentJobRunLogID',  
       @vcRegValue OUTPUT  
         
SET  @intJobRunLogID = @vcRegValue  
  
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
IF @@ERROR != 0     
 BEGIN    
  SET @intError = 1    
  GOTO ERRORHANDLER    
 END   
  
/******************************************************************
  Set Run Date
*******************************************************************/	
SET @varLogMsg = 'Set Run Date'	

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'JobRunDate',
							@vcRegValue OUTPUT
							
IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
	SET @runDate = GetDate()
END
ELSE
BEGIN
	SET @runDate = CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END

 
/******************************************************************                        
  Set Weekly Run                        
*******************************************************************/                         
Set @varLogMsg = 'Set Weekly Run'                         
                        
Exec sp_mapGetDBRegValue @intClientID,                         
      @intJobID,                         
      'WeeklyRun',                        
      @vcRegValue OUTPUT                        
                               
If (@vcRegValue Is Null or IsNumeric(@vcRegValue) = 0)                        
Begin                        
 Set @WeeklyRun = 1                        
End                        
Else                        
Begin                        
 Set @WeeklyRun = Cast (@vcRegValue As bit)
End                        
                        
Set @vcRegValue = NULL                        
                         
Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@WeeklyRun,101)
                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
              

/******************************************************************        
 Set BAS run date      
*******************************************************************/         
Set @varLogMsg = 'Get BAS run date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'BASRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @BasRunDate = Convert (DateTime, convert(varchar(20),dateadd(dd,-1,@runDate),112))      
 End        
Else        
 Begin        
  Set @BasRunDate = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

declare @PriorMonthBasRunDate datetime = dateadd(dd,-1,@runDate)

declare @MonthDay int = day(@PriorMonthBasRunDate)




if @MonthDay > 19
begin
	select @dtPayStart = dateadd(m,1,dateadd(dd,0,DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate), 0)))
	select @dtPayEnd = dateadd(dd,14,@dtPayStart)
end

if @MonthDay > 5 and @MonthDay < 19
begin
	select @dtPayEnd = DATEADD(d, -1, DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate) + 1, 0))
	select @dtPayStart = dateadd(dd,15,DATEADD(m, DATEDIFF(m, 0, @PriorMonthBasRunDate), 0) )
end
 
 select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

 if @WeeklyRun = 1
begin
	select @dtPayEnd = @RunDate
	select @dtPayStart = dateadd(dd,-6, @dtPayEnd)
	select @PriorMonthBasRunDate = dateadd(dd,-1,@dtPayStart)
end


/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/ 

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID INTO #t
FROM basIndividualAgreement IA
	INNER JOIN basClaim C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimStatus CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	Inner JOIN basClaimPayment CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID		
		--AND CP.ClaimPaymentRecordCreateTimestamp >= @dtPayStart
	Inner Join basClaimantInfo CI
		ON CI.mapClientID = IA.mapClientID 
		and CI.mapJobID = IA.mapJobID 
		and CI.ClaimID = IA.ClaimID 
		and CI.DisabilityBeginDate >= '20070101'
WHERE IA.mapJobID = @intJobID
	AND M.OCIStatusReason NOT IN ('Marked Up In Error')
	AND C.AdminAreaCode NOT IN ('LIF')
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 
 
/*************************************************************************
 Move BAS data into the DataIOMember table
*************************************************************************/ 
  
SET  @varLogMsg = 'Move BAS data into the DataIOMember table'  
  
INSERT INTO	DataIOMember
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[MemberGUID]
		,[TestFlag]
		,[RelationCode]
		,[SSN]
		,[DependentOrder]
		,[BeneficiaryCode]
		,[VerificationFlag]
		,[VerificationEffectiveDate]
		,[EmploymentStatusCode]
		,[EmploymentStatusEffectiveDate]
		,[MemberStatusCode]
		,[MemberStatusEffectiveDate]
		,[ClassCode]
		,[ClassEffectiveDate]
		,[LocationCode]
		,[LocationEffectiveDate]
		,[DepartmentCode]
		,[DepartmentEffectiveDate]
		,[JobTitleCode]
		,[JobTitleEffectiveDate]
		,[OccupationCode]
		,[HoursWorkedPerWeek]
		,[PayCycleCode]
		,[PayStatusCode]
		,[PayCheckFreq]
		,[BirthDate]
		,[BirthState]
		,[HireDate]
		,[RehireDate]
		,[AdjustedHireDate]
		,[TerminationDate]
		,[RetirementDate]
		,[LOABeginDate]
		,[LOAEndDate]
		,[LOAStatusCode]
		,[LOAPayStatusCode]
		,[LTDBeginDate]
		,[LTDEndDate]
		,[DeathDate]
		,[DisabledFlag]
		,[LoginUserName]
		,[LoginPassword]
		,[GenderCode]
		,[MaritalStatusCode]
		,[NamePrefix]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast]
		,[NameSuffix]
		,[Address1]
		,[Address2]
		,[City]
		,[State]
		,[Zip]
		,[County]
		,[Country]
		,[AddressEffectiveDate]
		,[OverrideEligibilityFlag]
		,[OverrideZip]
		,[OverrideState]
		,[HomePhone]
		,[CellPhone]
		,[WorkPhone]
		,[WorkPhoneExt]
		,[Fax]
		,[Email])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,'E'									-- [RelationCode]
		,TaxPayer.TaxPayerID					-- [SSN]
		,NULL									-- [DependentOrder]
		,NULL									-- [BeneficiaryCode]
		,NULL									-- [VerificationFlag]
		,NULL									-- [VerificationEffectiveDate]
		,NULL									-- [EmploymentStatusCode]
		,NULL									-- [EmploymentStatusEffectiveDate]
		,NULL									-- [MemberStatusCode]
		,NULL									-- [MemberStatusEffectiveDate]
		,NULL									-- [ClassCode]
		,NULL									-- [ClassEffectiveDate]
		,NULL									-- [LocationCode]
		,NULL									-- [LocationEffectiveDate]
		,NULL									-- [DepartmentCode]
		,NULL									-- [DepartmentEffectiveDate]
		,NULL									-- [JobTitleCode]
		,NULL									-- [JobTitleEffectiveDate]
		,NULL									-- [OccupationCode]
		,NULL									-- [HoursWorkedPerWeek]
		,NULL									-- [PayCycleCode]
		,NULL									-- [PayStatusCode]
		,NULL									-- [PayCheckFreq]
		,Individual.BirthDate					-- [BirthDate]
		,NULL									-- [BirthState]
		,NULL									-- [HireDate]
		,NULL									-- [RehireDate]
		,NULL									-- [AdjustedHireDate]
		,NULL									-- [TerminationDate]			
		,NULL									-- [RetirementDate]			
		,NULL									-- [LOABeginDate]
		,NULL									-- [LOAEndDate]
		,NULL									-- [LOAStatusCode]
		,NULL									-- [LOAPayStatusCode]
		,NULL									-- [LTDBeginDate]
		,NULL									-- [LTDEndDate]
		,Individual.DeathDate					-- [DeathDate]			
		,NULL									-- [DisabledFlag]
		,NULL									-- [LoginUserName]
		,NULL									-- [LoginPassword]
		,Individual.GenderCode					-- [GenderCode]
		,NULL									-- [MaritalStatusCode]
		,IName.PrefixCode						-- [NamePrefix]
		,IName.FirstName						-- [NameFirst]
		,IName.MiddleName						-- [NameMiddle]
		,IName.LastName							-- [NameLast]
		,IName.SuffixText						-- [NameSuffix]
		,IAddress.FirstLineAddress				-- [Address1]
		,IAddress.SecondLineAddress				-- [Address2]
		,IAddress.CityName						-- [City]
		,IAddress.SecondaryJurisdictionCode		-- [State]
		,IAddress.PostalCode					-- [Zip]
		,IAddress.CountyCode					-- [County]
		,NULL									-- [Country]
		,NULL									-- [AddressEffectiveDate]
		,NULL									-- [OverrideEligibilityFlag]
		,NULL									-- [OverrideZip]
		,NULL									-- [OverrideState]
		,NULL									-- [HomePhone]
		,NULL									-- [CellPhone]
		,NULL									-- [WorkPhone]
		,NULL									-- [WorkPhoneExt]
		,NULL									-- [Fax]
		,NULL									-- [Email]
FROM #t Tmp
	INNER JOIN basIndividual Individual
		ON Tmp.ClaimantCustomerID = Individual.CustomerID
	INNER JOIN basTaxPayerID TaxPayer
		ON Tmp.ClaimantCustomerID = TaxPayer.CustomerID		
	INNER JOIN basIndividualName IName
		ON Tmp.ClaimantCustomerID = IName.CustomerID
	LEFT JOIN basIndividualAddress IAddress
		ON Tmp.ClaimantCustomerID = IAddress.CustomerID		
WHERE IAddress.LocationStatusCode = 'PMN'
	AND Individual.mapJobID = @intJobID
	AND IName.mapJobID = @intJobID
	AND IAddress.mapJobID = @intJobID
	AND TaxPayer.mapJobID = @intJobID
AND        
 Individual.BeginRowDate <= @BasRunDate AND Individual.EndRowDate >= @BasRunDate          
AND        
 IName.BeginRowDate <= @BasRunDate AND IName.EndRowDate >= @BasRunDate          
AND        
 IAddress.BeginRowDate <= @BasRunDate AND IAddress.EndRowDate >= @BasRunDate          
AND        
 TaxPayer.BeginRowDate <= @BasRunDate AND TaxPayer.EndRowDate >= @BasRunDate          
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOClaim table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaim table'  

INSERT INTO	DataIOClaim
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]	
			
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
		,[ClaimantCustomerID]
		,[UserID]
		,[AdminAreaCode]
		,[UserGroupID]
		,[ClaimReceiveDate]
		,[EmployeeFormReceiveCode]
		,[EmployerFormReceiveCode]
		,[MedicalInformationReceiveCode]
		,[ClaimSourceSystemCode]
		,[SourceSystemClaimID]
		,[UPCEmployeePolicyCode]
		,[ClaimLitigation]
		,[ClaimEditCode]
		,[LastPaymentEndDate]
		,[ClaimFileLocationCode]
		,[ClaimConversionDate]
		,[LeadDayQuantity]
		,[RecurrentClaimFICAComponentCode]
		,[ClaimPhaseCode]
		,[CashFlowPlusIndicatorCode]
		,[BuyoutIndicatorCode]
		,[TakeoverClaimIndicatorCode]
		,[ClaimInformationCompleteDate]
		,[ClaimTypeCode]
		,[ClaimPaymentFrequencyCode]
		,[LifeClaimedAmount]
		,[ADDClaimantAmount]
		,[GroupUniversalLifeIndicatorCode]
		,[ReinsuranceIndicatorCode]
		,[ExtractDate]
		,[NavilinkIndicatorCode]
		,[InsuringEntityCode]
		,[CCPPlatformIndicatorCode])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]
			
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.UserID                           	-- [UserID]
		,C.AdminAreaCode                    	-- [AdminAreaCode]
		,C.UserGroupID                      	-- [UserGroupID]
		,C.ClaimReceiveDate                 	-- [ClaimReceiveDate]
		,C.EmployeeFormReceiveCode          	-- [EmployeeFormReceiveCode]
		,C.EmployerFormReceiveCode          	-- [EmployerFormReceiveCode]
		,C.MedicalInformationReceiveCode    	-- [MedicalInformationReceiveCode]
		,C.ClaimSourceSystemCode            	-- [ClaimSourceSystemCode]
		,C.SourceSystemClaimID              	-- [SourceSystemClaimID]
		,C.UPCEmployeePolicyCode            	-- [UPCEmployeePolicyCode]
		,C.ClaimLitigation                  	-- [ClaimLitigation]
		,C.ClaimEditCode                    	-- [ClaimEditCode]
		,C.LastPaymentEndDate               	-- [LastPaymentEndDate]
		,C.ClaimFileLocationCode            	-- [ClaimFileLocationCode]
		,C.ClaimConversionDate              	-- [ClaimConversionDate]
		,C.LeadDayQuantity                  	-- [LeadDayQuantity]
		,C.RecurrentClaimFICAComponentCode  	-- [RecurrentClaimFICAComponentCode]
		,C.ClaimPhaseCode                   	-- [ClaimPhaseCode]
		,C.CashFlowPlusIndicatorCode        	-- [CashFlowPlusIndicatorCode]
		,C.BuyoutIndicatorCode              	-- [BuyoutIndicatorCode]
		,C.TakeoverClaimIndicatorCode       	-- [TakeoverClaimIndicatorCode]
		,C.ClaimInformationCompleteDate     	-- [ClaimInformationCompleteDate]
		,C.ClaimTypeCode                    	-- [ClaimTypeCode]
		,C.ClaimPaymentFrequencyCode        	-- [ClaimPaymentFrequencyCode]
		,C.LifeClaimedAmount                	-- [LifeClaimedAmount]
		,C.ADDClaimantAmount                	-- [ADDClaimantAmount]
		,C.GroupUniversalLifeIndicatorCode  	-- [GroupUniversalLifeIndicatorCode]
		,C.ReinsuranceIndicatorCode         	-- [ReinsuranceIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
		,C.NavilinkIndicatorCode            	-- [NavilinkIndicatorCode]
		,C.InsuringEntityCode               	-- [InsuringEntityCode]
		,C.CCPPlatformIndicatorCode         	-- [CCPPlatformIndicatorCode]
FROM basClaim C
	INNER JOIN #t Tmp
		ON Tmp.ClaimID = C.ClaimID
WHERE C.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 

/*************************************************************************
 Move BAS data into the DataIOClaimPayment table
*************************************************************************/ 

SET @varLogMsg = 'Move BAS data into the DataIOClaimPayment table'  

INSERT INTO	DataIOClaimPayment
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[ClaimPaymentID]
		,[BeginRowDate]
		,[EndRowDate]
		,[ClaimPaymentRecordCreateTimestamp]
		,[ServiceTypeCode]
		,[PaymentTypeCode]
		,[PaymentScheduleUserID]
		,[ApproverUserID]
		,[CompanyFundCode]
		,[CompanyFundBankID]
		,[CompanyFundBankSequenceID]
		,[ClaimPaymentTransmissionMethodCode]
		,[DirectDepositCode]
		,[ClaimPaymentAmount]
		,[PayeeCustomerID]
		,[PayeeInternalSequenceID]
		,[RoutingMethodCode]
		,[ReissueCode]
		,[PaymentPeriodBeginDate]
		,[PaymentPeriodEndDate]
		,[ClaimPaymentDisplayID]
		,[PolicyFICAMatchIndicatorCode]
		,[AlternateFundingTypeCode]
		,[CheckDate]
		,[ExtractDate])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.ClaimPaymentRecordCreateTimestamp	-- [ClaimPaymentRecordCreateTimestamp]
		,C.ServiceTypeCode                  	-- [ServiceTypeCode]
		,C.PaymentTypeCode                  	-- [PaymentTypeCode]
		,C.PaymentScheduleUserID            	-- [PaymentScheduleUserID]
		,C.ApproverUserID                   	-- [ApproverUserID]
		,C.CompanyFundCode                  	-- [CompanyFundCode]
		,C.CompanyFundBankID                	-- [CompanyFundBankID]
		,C.CompanyFundBankSequenceID        	-- [CompanyFundBankSequenceID]
		,C.ClaimPaymentTransmissionMethodCode	-- [ClaimPaymentTransmissionMethodCode]
		,C.DirectDepositCode                	-- [DirectDepositCode]
		,C.ClaimPaymentAmount               	-- [ClaimPaymentAmount]
		,C.PayeeCustomerID                  	-- [PayeeCustomerID]
		,C.PayeeInternalSequenceID          	-- [PayeeInternalSequenceID]
		,C.RoutingMethodCode                	-- [RoutingMethodCode]
		,C.ReissueCode                      	-- [ReissueCode]
		,C.PaymentPeriodBeginDate           	-- [PaymentPeriodBeginDate]
		,C.PaymentPeriodEndDate             	-- [PaymentPeriodEndDate]
		,C.ClaimPaymentDisplayID            	-- [ClaimPaymentDisplayID]
		,C.PolicyFICAMatchIndicatorCode     	-- [PolicyFICAMatchIndicatorCode]
		,C.AlternateFundingTypeCode         	-- [AlternateFundingTypeCode]
		,C.CheckDate                        	-- [CheckDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPayment C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate         

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END 


   
/*************************************************************************                    
 Move BAS data into the DataIOComponentPayee table                    
*************************************************************************/                     
                    
SET  @varLogMsg = 'Move BAS data into the DataIOComponentPayee table'                    
                    
INSERT INTO DataIOComponentPayee                    
  ([mapJobID]                    
  ,[mapJobRunLogID]                    
  ,[mapDirectionFlag]                    
  ,[mapSystemID]                    
  ,[mapClientID]                    
  ,[mapRecordType]                    
  ,[mapActionCode]                    
  ,[mapErrorCode]                    
  ,[ClientGroupID]                    
  ,[ClientKey]                    
  ,[SubscriberID]                    
  ,[MemberID]                       
                      
  ,[ClaimID]                    
  ,[PaymentTypeCode]                    
  ,[ComponentCode]                    
  ,[BeginDate]                    
  ,[SecondaryJurisdictionCode]                    
  ,[PayeeCustomerID]                    
  ,[PayeeInternalSequenceID]                    
  ,[PayeeRecordCreateTimestamp]                    
  ,[AssignorCustomerID]                    
  ,[AssignorInternalSequenceID]                    
  ,[BeginRowDate]                    
  ,[EndRowDate]                    
  ,[SecondaryJurisdictionTypeCode]                    
  ,[EndDate]                    
  ,[RowCreateDate]                    
  ,[UserCreateID]                    
  ,[UserUpdateID]                    
  ,[ComponentAmount]                    
  ,[ServiceTypeCode]                    
  ,[AdvicetoPayServiceBenefitPercent]                    
  ,[BatchProcessCode]                    
  ,[PayeeCurrentStatusCode]                    
  ,[DeleteDate]                    
  ,[ExtractDate])                    
SELECT DISTINCT  @intJobID        -- [mapJobID]                    
  ,@intJobRunLogID      -- [mapJobRunLogID]                    
  ,@intDirectionFlag      -- [mapDirectionFlag]                    
  ,@intSystemID       -- [mapSystemID]                    
  ,@intClientID       -- [mapClientID]                    
  ,NULL         -- [mapRecordType]                    
  ,NULL         -- [mapActionCode]                    
  ,NULL         -- [mapErrorCode]                    
  ,NULL         -- [ClientGroupID]                    
  ,NULL         -- [ClientKey]                    
  ,Tmp.ClaimantCustomerID     -- [SubscriberID]                    
  ,Tmp.ClaimantCustomerID     -- [MemberID]                    
                       
  ,C.ClaimID                           -- [ClaimID]                    
  ,C.PaymentTypeCode                   -- [PaymentTypeCode]                    
  ,C.ComponentCode                     -- [ComponentCode]                    
  ,C.BeginDate                         -- [BeginDate]                    
  ,C.SecondaryJurisdictionCode -- [SecondaryJurisdictionCode]                    
  ,C.PayeeCustomerID -- [PayeeCustomerID]                    
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID]                    
  ,C.PayeeRecordCreateTimestamp        -- [PayeeRecordCreateTimestamp]                    
  ,C.AssignorCustomerID                -- [AssignorCustomerID]                    
  ,C.AssignorInternalSequenceID        -- [AssignorInternalSequenceID]                    
  ,C.BeginRowDate                      -- [BeginRowDate]                    
  ,C.EndRowDate                        -- [EndRowDate]                    
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]                    
  ,C.EndDate        -- [EndDate]                    
  ,C.RowCreateDate                     -- [RowCreateDate]                    
  ,C.UserCreateID                      -- [UserCreateID]                    
  ,C.UserUpdateID                      -- [UserUpdateID]                    
  ,C.ComponentAmount                   -- [ComponentAmount]                    
  ,C.ServiceTypeCode                   -- [ServiceTypeCode]                    
  ,C.AdvicetoPayServiceBenefitPercent  -- [AdvicetoPayServiceBenefitPercent]                    
  ,C.BatchProcessCode                  -- [BatchProcessCode]                    
  ,C.PayeeCurrentStatusCode            -- [PayeeCurrentStatusCode]                    
  ,C.DeleteDate                        -- [DeleteDate]                    
  ,C.ExtractDate                       -- [ExtractDate]                    
FROM basComponentPayee C                    
INNER JOIN #t Tmp      
  ON C.ClaimID = Tmp.ClaimID      
    
WHERE C.mapJobID = @intJobID      
                          
               
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                     
                    
                

/*************************************************************************
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo table'  

INSERT INTO	DataIOClaimantInfo
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[UserCreateID]
		,[ClaimantCustomerID]
		,[ClaimantInsuredRelationshipTypeCode]
		,[DisabilityEventCode]
		,[OccupationRelatedCode]
		,[PrimaryDiagnosisCode]
		,[SecondaryDiagnosisCode]
		,[DisabilityBeginDate]
		,[ClaimResolutionExpectedDate]
		,[FirstTreatmentDate]
		,[FirstHospitalizationBeginDate]
		,[ActualMaternityDeliveryDate]
		,[DisabilityCertifyEndDate]
		,[BASOccupationCode]
		,[JobTitleText]
		,[WorkLevelCode]
		,[ParttimeRTWDate]
		,[LastWorkDate]
		,[FulltimeRTWDate]
		,[LossDate]
		,[EventCauseCode]
		,[CatastrophicEventCode]
		,[StudentIndicatorCode]
		,[HandicappedIndicatorCode]
		,[ExtractDate])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]
			
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.ClaimantInsuredRelationshipTypeCode	-- [ClaimantInsuredRelationshipTypeCode]
		,C.DisabilityEventCode              	-- [DisabilityEventCode]
		,C.OccupationRelatedCode            	-- [OccupationRelatedCode]
		,C.PrimaryDiagnosisCode             	-- [PrimaryDiagnosisCode]
		,C.SecondaryDiagnosisCode           	-- [SecondaryDiagnosisCode]
		,C.DisabilityBeginDate              	-- [DisabilityBeginDate]
		,C.ClaimResolutionExpectedDate      	-- [ClaimResolutionExpectedDate]
		,C.FirstTreatmentDate               	-- [FirstTreatmentDate]
		,C.FirstHospitalizationBeginDate    	-- [FirstHospitalizationBeginDate]
		,C.ActualMaternityDeliveryDate      	-- [ActualMaternityDeliveryDate]
		,C.DisabilityCertifyEndDate         	-- [DisabilityCertifyEndDate]
		,C.BASOccupationCode                	-- [BASOccupationCode]
		,C.JobTitleText                     	-- [JobTitleText]
		,C.WorkLevelCode                    	-- [WorkLevelCode]
		,C.ParttimeRTWDate                  	-- [ParttimeRTWDate]
		,C.LastWorkDate                     	-- [LastWorkDate]
		,C.FulltimeRTWDate                  	-- [FulltimeRTWDate]
		,C.LossDate                         	-- [LossDate]
		,C.EventCauseCode                   	-- [EventCauseCode]
		,C.CatastrophicEventCode            	-- [CatastrophicEventCode]
		,C.StudentIndicatorCode             	-- [StudentIndicatorCode]
		,C.HandicappedIndicatorCode         	-- [HandicappedIndicatorCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimantInfo C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		
/*************************************************************************
 Move BAS data into the DataIOClaimPaymentDetail table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail table'  

INSERT INTO	DataIOClaimPaymentDetail
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[ClaimPaymentID]
		,[BeginRowDate]
		,[EndRowDate]
		,[ComponentCode]
		,[BeginDate]
		,[SecondaryJurisdictionCode]
		,[SecondaryJurisdictionTypeCode]
		,[EndDate]
		,[ComponentAmount]
		,[AdvisetoPayServiceBenefitPercent]
		,[EOBTextID]
		,[ExtractDate])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.ComponentCode                    	-- [ComponentCode]
		,C.BeginDate                        	-- [BeginDate]
		,C.SecondaryJurisdictionCode        	-- [SecondaryJurisdictionCode]
		,C.SecondaryJurisdictionTypeCode    	-- [SecondaryJurisdictionTypeCode]
		,C.EndDate                          	-- [EndDate]
		,C.ComponentAmount                  	-- [ComponentAmount]
		,C.AdvisetoPayServiceBenefitPercent 	-- [AdvisetoPayServiceBenefitPercent]
		,C.EOBTextID                        	-- [EOBTextID]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPaymentDetail C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
		And C.BeginRowDate <= @dtPayEnd
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOClaimPaymentStatus table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentStatus table'

INSERT INTO	DataIOClaimPaymentStatus
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[ClaimPaymentID]
		,[PaymentStatusRecordCreateTimestamp]
		,[BeginRowDate]
		,[EndRowDate]
		,[UserCreateID]
		,[ClaimPaymentStatusCode]
		,[SourceModuleID]
		,[BatchCycleDate]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.ClaimPaymentID                   	-- [ClaimPaymentID]
		,C.PaymentStatusRecordCreateTimestamp	-- [PaymentStatusRecordCreateTimestamp]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.ClaimPaymentStatusCode           	-- [ClaimPaymentStatusCode]
		,C.SourceModuleID                   	-- [SourceModuleID]
		,C.BatchCycleDate                   	-- [BatchCycleDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimPaymentStatus C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimPaymentID = Tmp.ClaimPaymentID
WHERE C.mapJobID = @intJobID
	
/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement table'  

INSERT INTO	DataIOIndividualAgreement
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[AdministrationAreaCode]
		,[UserCreateID]
		,[UserUpdateID]
		,[InvalidReasonCode]
		,[ClaimantCustomerID]
		,[IndividualCoverageSelectionDate]
		,[PolicyAutomatedSystemCode]
		,[CoverageAutomatedSystemCode]
		,[IndividualCoverageEffectiveDate]
		,[PolicyID]
		,[DivisionID]
		,[TemporaryInsuranceIndicatorCode]
		,[AntiSelectionIndicatorCode]
		,[IndividualCoverageTerminationDate]
		,[ReportLocationCustomerID]
		,[ReportLocationInternalSequenceID]
		,[ReportGroupID]
		,[PayGroupID]
		,[CCPBillControlIdentifier]
		,[CCPSectionNumberIdentifier]
		,[CCPIndividualAgreementIdentifier]
		,[CCPPortabilityIndicator]
		,[D_RNS]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,I.ClaimantCustomerID					-- [SubscriberID]
		,I.ClaimantCustomerID					-- [MemberID]	
		
		,I.ClaimID                          	-- [ClaimID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.AdministrationAreaCode           	-- [AdministrationAreaCode]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.InvalidReasonCode                	-- [InvalidReasonCode]
		,I.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,I.IndividualCoverageSelectionDate  	-- [IndividualCoverageSelectionDate]
		,I.PolicyAutomatedSystemCode        	-- [PolicyAutomatedSystemCode]
		,I.CoverageAutomatedSystemCode      	-- [CoverageAutomatedSystemCode]
		,I.IndividualCoverageEffectiveDate  	-- [IndividualCoverageEffectiveDate]
		,I.PolicyID                         	-- [PolicyID]
		,I.DivisionID                       	-- [DivisionID]
		,I.TemporaryInsuranceIndicatorCode  	-- [TemporaryInsuranceIndicatorCode]
		,I.AntiSelectionIndicatorCode       	-- [AntiSelectionIndicatorCode]
		,I.IndividualCoverageTerminationDate	-- [IndividualCoverageTerminationDate]
		,I.ReportLocationCustomerID         	-- [ReportLocationCustomerID]
		,I.ReportLocationInternalSequenceID 	-- [ReportLocationInternalSequenceID]
		,I.ReportGroupID                    	-- [ReportGroupID]
		,I.PayGroupID                       	-- [PayGroupID]
		,I.CCPBillControlIdentifier         	-- [CCPBillControlIdentifier]
		,I.CCPSectionNumberIdentifier       	-- [CCPSectionNumberIdentifier]
		,I.CCPIndividualAgreementIdentifier 	-- [CCPIndividualAgreementIdentifier]
		,I.CCPPortabilityIndicator          	-- [CCPPortabilityIndicator]
		,I.D_RNS                            	-- [D_RNS]
		,I.ExtractDate                      	-- [ExtractDate]
FROM basIndividualAgreement I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
		AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobId = @intJobID
  and I.BeginRowDate   <= @BasRunDate
  and i.EndRowDate >= @BasRunDate       
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	


/*************************************************************************
 Move BAS data into the DataIOIndividualPlan table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualPlan table'  

INSERT INTO	DataIOIndividualPlan
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		
		,[ClaimID]
		,[PlanID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[AgreementID]
		,[PackageID]
		,[ProductID]
		,[ProductEligibilityGroupID]
		,[EligibilityGroupLabelCode]
		,[ChoiceID]
		,[PlanLevelCode]
		,[UserCreateID]
		,[UserUpdateID]
		,[InvalidReasonCode]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,I.ClaimID								-- [ClaimID]
		,I.PlanID								-- [PlanID]
		,I.BeginRowDate							-- [BeginRowDate]
		,I.EndRowDate							-- [EndRowDate]
		,I.RowCreateDate						-- [RowCreateDate]
		,I.AgreementID							-- [AgreementID]
		,I.PackageID							-- [PackageID]
		,I.ProductID							-- [ProductID]
		,I.ProductEligibilityGroupID			-- [ProductEligibilityGroupID]
		,I.EligibilityGroupLabelCode			-- [EligibilityGroupLabelCode]
		,I.ChoiceID								-- [ChoiceID]
		,I.PlanLevelCode						-- [PlanLevelCode]
		,I.UserCreateID							-- [UserCreateID]
		,I.UserUpdateID							-- [UserUpdateID]
		,I.InvalidReasonCode					-- [InvalidReasonCode]
		,I.ExtractDate							-- [ExtractDate]
FROM basIndividualPlan I
INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
WHERE I.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOInsuredClaimInfo table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOInsuredClaimInfo table'

INSERT INTO	DataIOInsuredClaimInfo
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[EmployeeCustomerID]
		,[EmployeeHireDate]
		,[RetireeIndicatorCode]
		,[EmployeeID]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,I.ClaimID                          	-- [ClaimID]
		,I.BeginRowDate                     	-- [BeginRowDate]
		,I.EndRowDate                       	-- [EndRowDate]
		,I.EmployeeCustomerID               	-- [EmployeeCustomerID]
		,I.EmployeeHireDate                 	-- [EmployeeHireDate]
		,I.RetireeIndicatorCode             	-- [RetireeIndicatorCode]
		,I.EmployeeID                       	-- [EmployeeID]
		,I.RowCreateDate                    	-- [RowCreateDate]
		,I.UserCreateID                     	-- [UserCreateID]
		,I.UserUpdateID                     	-- [UserUpdateID]
		,I.ExtractDate                      	-- [ExtractDate]
FROM basInsuredClaimInfo I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID		
WHERE I.mapJobId = @intJobID	

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		
/*************************************************************************
 Move BAS data into the DataIOSTDClaimCoverage table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOSTDClaimCoverage table'

INSERT INTO	DataIOSTDClaimCoverage
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
		,[InvalidReasonCode]
		,[ClaimantCustomerID]
		,[PlanEarningsAmount]
		,[EarningsFrequencyModeCode]
		,[EmployeeAlterTaxContributionPercent]
		,[EmployeeAlterTaxOverrideCode]
		,[PlanEliminationQuantity]
		,[PlanEliminationModeCode]
		,[PlanEliminationPeriodEndDate]
		,[DurationBasisCode]
		,[PlanMaximumDurationQuantity]
		,[PlanMaximumDurationModeCode]
		,[PlanMaximumDurationDate]
		,[PlanBasicBenefitAmount]
		,[PlanMinimumBenefitAmount]
		,[UserEliminationDayQuantity]
		,[UserEliminationPeriodEndDate]
		,[UserMaximumDurationQuantity]
		,[UserMaximumDurationModeCode]
		,[UserMaximumDurationDayQuantity]
		,[UserMaximumDurationDate]
		,[CGFSBenefitPercent]
		,[WorkWeekQuantity]
		,[MonthlyBasisCode]
		,[ClaimPayFrequencyCode]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.InvalidReasonCode                	-- [InvalidReasonCode]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.PlanEarningsAmount               	-- [PlanEarningsAmount]
		,C.EarningsFrequencyModeCode        	-- [EarningsFrequencyModeCode]
		,C.EmployeeAlterTaxContributionPercent	-- [EmployeeAlterTaxContributionPercent]
		,C.EmployeeAlterTaxOverrideCode     	-- [EmployeeAlterTaxOverrideCode]
		,C.PlanEliminationQuantity          	-- [PlanEliminationQuantity]
		,C.PlanEliminationModeCode          	-- [PlanEliminationModeCode]
		,C.PlanEliminationPeriodEndDate     	-- [PlanEliminationPeriodEndDate]
		,C.DurationBasisCode                	-- [DurationBasisCode]
		,C.PlanMaximumDurationQuantity      	-- [PlanMaximumDurationQuantity]
		,C.PlanMaximumDurationModeCode      	-- [PlanMaximumDurationModeCode]
		,C.PlanMaximumDurationDate          	-- [PlanMaximumDurationDate]
		,C.PlanBasicBenefitAmount           	-- [PlanBasicBenefitAmount]
		,C.PlanMinimumBenefitAmount         	-- [PlanMinimumBenefitAmount]
		,C.UserEliminationDayQuantity       	-- [UserEliminationDayQuantity]
		,C.UserEliminationPeriodEndDate     	-- [UserEliminationPeriodEndDate]
		,C.UserMaximumDurationQuantity      	-- [UserMaximumDurationQuantity]
		,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
		,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
		,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
		,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
		,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
		,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
		,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basSTDClaimCoverage C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOLTDClaimCoverage table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage table'

INSERT INTO	DataIOLTDClaimCoverage
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
		,[InvalidReasonCode]
		,[ClaimantCustomerID]
		,[PlanEarningsAmount]
		,[EarningsFrequencyModeCode]
		,[RetirementPriorYearContributionAmount]
		,[EmployeeAlterTaxContributionPercent]
		,[EmployeeAlterTaxOverrideCode]
		,[PlanEliminationQuantity]
		,[PlanEliminationModeCode]
		,[PlanEliminationPeriodEndDate]
		,[PlanDefinitionDisabilityTransitionDate]
		,[PlanMaximumDurationQuantity]
		,[PlanMaximumDurationModeCode]
		,[PlanMaximumDurationDate]
		,[DurationBasisCode]
		,[MonthEndAdjustmentCode]
		,[InterimPlanDurationDate]
		,[PlanBasicBenefitAmount]
		,[PlanMinimumBenefitAmount]
		,[PlanPensionBenefitAmount]
		,[RiderTypeCode]
		,[UserMaximumDurationModeCode]
		,[UserEliminationDayQuantity]
		,[UserEliminationPeriodEndDate]
		,[UserDefinitionDisabilityTransitionDate]
		,[UserMaximumDurationQuantity]
		,[UserMaximumDurationDayQuantity]
		,[UserMaximumDurationDate]
		,[CGFSBenefitPercent]
		,[WorkWeekQuantity]
		,[MonthlyBasisCode]
		,[ClaimPayFrequencyCode]
		,[PlanDurationRemainderQuantity]
		,[PlanDurationRemainderModeCode]
		,[ExtractDate])
SELECT DISTINCT	@intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,C.ClaimantCustomerID					-- [SubscriberID]
		,C.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.InvalidReasonCode                	-- [InvalidReasonCode]
		,C.ClaimantCustomerID               	-- [ClaimantCustomerID]
		,C.PlanEarningsAmount               	-- [PlanEarningsAmount]
		,C.EarningsFrequencyModeCode        	-- [EarningsFrequencyModeCode]
		,C.RetirementPriorYearContributionAmount-- [RetirementPriorYearContributionAmount]
		,C.EmployeeAlterTaxContributionPercent	-- [EmployeeAlterTaxContributionPercent]
		,C.EmployeeAlterTaxOverrideCode     	-- [EmployeeAlterTaxOverrideCode]
		,C.PlanEliminationQuantity          	-- [PlanEliminationQuantity]
		,C.PlanEliminationModeCode          	-- [PlanEliminationModeCode]
		,C.PlanEliminationPeriodEndDate     	-- [PlanEliminationPeriodEndDate]
		,C.PlanDefinitionDisabilityTransitionDate-- [PlanDefinitionDisabilityTransitionDate]
		,C.PlanMaximumDurationQuantity      	-- [PlanMaximumDurationQuantity]
		,C.PlanMaximumDurationModeCode      	-- [PlanMaximumDurationModeCode]
		,C.PlanMaximumDurationDate          	-- [PlanMaximumDurationDate]
		,C.DurationBasisCode                	-- [DurationBasisCode]
		,C.MonthEndAdjustmentCode           	-- [MonthEndAdjustmentCode]
		,C.InterimPlanDurationDate          	-- [InterimPlanDurationDate]
		,C.PlanBasicBenefitAmount           	-- [PlanBasicBenefitAmount]
		,C.PlanMinimumBenefitAmount         	-- [PlanMinimumBenefitAmount]
		,C.PlanPensionBenefitAmount         	-- [PlanPensionBenefitAmount]
		,C.RiderTypeCode                    	-- [RiderTypeCode]
		,C.UserMaximumDurationModeCode      	-- [UserMaximumDurationModeCode]
		,C.UserEliminationDayQuantity       	-- [UserEliminationDayQuantity]
		,C.UserEliminationPeriodEndDate     	-- [UserEliminationPeriodEndDate]
		,C.UserDefinitionDisabilityTransitionDate-- [UserDefinitionDisabilityTransitionDate]
		,C.UserMaximumDurationQuantity      	-- [UserMaximumDurationQuantity]
		,C.UserMaximumDurationDayQuantity   	-- [UserMaximumDurationDayQuantity]
		,C.UserMaximumDurationDate          	-- [UserMaximumDurationDate]
		,C.CGFSBenefitPercent               	-- [CGFSBenefitPercent]
		,C.WorkWeekQuantity                 	-- [WorkWeekQuantity]
		,C.MonthlyBasisCode                 	-- [MonthlyBasisCode]
		,C.ClaimPayFrequencyCode            	-- [ClaimPayFrequencyCode]
		,C.PlanDurationRemainderQuantity    	-- [PlanDurationRemainderQuantity]
		,C.PlanDurationRemainderModeCode    	-- [PlanDurationRemainderModeCode]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basLTDClaimCoverage C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
		AND C.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE C.mapJobId = @intJobID		
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate   

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
		 
/*************************************************************************
 Move BAS data into the DataIOClaimStatus table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus table'

INSERT INTO	DataIOClaimStatus
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]		 
		
		,[ClaimID]
		,[BeginRowDate]
		,[EndRowDate]
		,[RowCreateDate]
		,[UserCreateID]
		,[UserUpdateID]
		,[UserGroupID]
		,[ClaimStatusEventCode]
		,[ClaimStatusTypeCode]
		,[ClaimStatusReasonCode]
		,[ClaimStatusEffectiveDate]
		,[ExtractDate])
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,Tmp.ClaimantCustomerID					-- [SubscriberID]
		,Tmp.ClaimantCustomerID					-- [MemberID]	
		
		,C.ClaimID                          	-- [ClaimID]
		,C.BeginRowDate                     	-- [BeginRowDate]
		,C.EndRowDate                       	-- [EndRowDate]
		,C.RowCreateDate                    	-- [RowCreateDate]
		,C.UserCreateID                     	-- [UserCreateID]
		,C.UserUpdateID                     	-- [UserUpdateID]
		,C.UserGroupID                      	-- [UserGroupID]
		,C.ClaimStatusEventCode             	-- [ClaimStatusEventCode]
		,C.ClaimStatusTypeCode              	-- [ClaimStatusTypeCode]
		,C.ClaimStatusReasonCode            	-- [ClaimStatusReasonCode]
		,C.ClaimStatusEffectiveDate         	-- [ClaimStatusEffectiveDate]
		,C.ExtractDate                      	-- [ExtractDate]
FROM basClaimStatus C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobId = @intJobID
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate                      

DROP TABLE #t

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Move BAS data into the DataIOPolicyDivision table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOPolicyDivision table'

INSERT INTO DataIOPolicyDivision
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]

		,[PolicyDivisionKey]
		,[PolicyID]
		,[DivisionID]
		,[BeginRowDate]
		,[EndRowDate]
		,[DivisionEffectiveDate]
		,[DivisionTerminationDate]
		,[DivisionTerminationReportedDate]
		,[DivisionTerminationReasonCode]
		,[CompanyBlockCode]
		,[ServiceOfficeCode]
		,[SICCode]
		,[StatisticalLocationJurisdictionCode]
		,[UnumCompanyCode]
		,[FirstDivisionName]
		,[SecondDivisionName]
		,[DivisionName]
		,[DivisionBillingCityName]
		,[DivisionBillingJurisdictionCode]
		,[DivisionBillingCountryName]
		,[DivisionBillingPostalCode]
		,[DivisionTypeCode]
		,[DivisionBillingAdministrationCode]
		,[InternetBillingIdentifier]
		,[CollectionsCode]
		,[SentToCollectionsDate]
		,[BillsPerYear]
		,[PayrollBasisCode]
		,[DividendOptionCode]
		,[UnumBuyoutCode]
		,[IndividualDisabilityLTDPackageCode]
		,[IndividualDisabilityLTDSalesCode]
		,[ServiceUnitCode]
		,[CustomerServiceRequestorCode]
		,[ClaimOfficeCode]
		,[FirstInsuranceSubtypeCode]
		,[SecondInsuranceSubtypeCode]
		,[CountrySegmentCode]
		,[BlueCollarPercent]
		,[GracePeriodQuantity]
		,[DivisionRowSourceName]
		,[AuditKey]
)
SELECT DISTINCT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,NULL									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		
		,P.PolicyDivisionKey					-- [PolicyDivisionKey]
		,P.PolicyID								-- [PolicyID]
		,P.DivisionID							-- [DivisionID]
		,P.BeginRowDate							-- [BeginRowDate]
		,P.EndRowDate							-- [EndRowDate]
		,P.DivisionEffectiveDate				-- [DivisionEffectiveDate]
		,P.DivisionTerminationDate				-- [DivisionTerminationDate]
		,P.DivisionTerminationReportedDate		-- [DivisionTerminationReportedDate]
		,P.DivisionTerminationReasonCode		-- [DivisionTerminationReasonCode]
		,P.CompanyBlockCode						-- [CompanyBlockCode]
		,P.ServiceOfficeCode					-- [ServiceOfficeCode]
		,P.SICCode								-- [SICCode]
		,P.StatisticalLocationJurisdictionCode	-- [StatisticalLocationJurisdictionCode]
		,P.UnumCompanyCode						-- [UnumCompanyCode]
		,P.FirstDivisionName					-- [FirstDivisionName]
		,P.SecondDivisionName					-- [SecondDivisionName]
		,P.DivisionName							-- [DivisionName]
		,P.DivisionBillingCityName				-- [DivisionBillingCityName]
		,P.DivisionBillingJurisdictionCode		-- [DivisionBillingJurisdictionCode]
		,P.DivisionBillingCountryName			-- [DivisionBillingCountryName]
		,P.DivisionBillingPostalCode			-- [DivisionBillingPostalCode]
		,P.DivisionTypeCode						-- [DivisionTypeCode]
		,P.DivisionBillingAdministrationCode	-- [DivisionBillingAdministrationCode]
		,P.InternetBillingIdentifier			-- [InternetBillingIdentifier]
		,P.CollectionsCode						-- [CollectionsCode]
		,P.SentToCollectionsDate				-- [SentToCollectionsDate]
		,P.BillsPerYear							-- [BillsPerYear]
		,P.PayrollBasisCode						-- [PayrollBasisCode]
		,P.DividendOptionCode					-- [DividendOptionCode]
		,P.UnumBuyoutCode						-- [UnumBuyoutCode]
		,P.IndividualDisabilityLTDPackageCode	-- [IndividualDisabilityLTDPackageCode]
		,P.IndividualDisabilityLTDSalesCode		-- [IndividualDisabilityLTDSalesCode]
		,P.ServiceUnitCode						-- [ServiceUnitCode]
		,P.CustomerServiceRequestorCode			-- [CustomerServiceRequestorCode]
		,P.ClaimOfficeCode						-- [ClaimOfficeCode]
		,P.FirstInsuranceSubtypeCode			-- [FirstInsuranceSubtypeCode]
		,P.SecondInsuranceSubtypeCode			-- [SecondInsuranceSubtypeCode]
		,P.CountrySegmentCode					-- [CountrySegmentCode]
		,P.BlueCollarPercent					-- [BlueCollarPercent]
		,P.GracePeriodQuantity					-- [GracePeriodQuantity]
		,P.DivisionRowSourceName				-- [DivisionRowSourceName]
		,P.AuditKey								-- [AuditKey]
FROM edmPolicyDivision P
	INNER JOIN DataIOIndividualAgreement IA
		ON P.PolicyID = IA.PolicyID
		AND P.DivisionID = IA.DivisionID
		AND P.mapJobID = IA.mapJobID
WHERE P.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************
 Populate Member Records for Customer Care Specialist
*************************************************************************/ 

SET  @varLogMsg = 'Populate Member Records for Customer Care Specialist'  
  
INSERT INTO	DataIOMember
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapRecordType]
		,[mapActionCode]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[SubscriberID]
		,[MemberID]
		,[MemberGUID]
		,[TestFlag]
		,[LoginUserName]
		,[NameFirst]
		,[NameMiddle]
		,[NameLast])
SELECT DISTINCT @intJobID						-- [mapJobID]
		,@intJobRunLogID						-- [mapJobRunLogID]
		,@intDirectionFlag						-- [mapDirectionFlag]
		,@intSystemID							-- [mapSystemID]
		,@intClientID							-- [mapClientID]
		,'ME'									-- [mapRecordType]
		,NULL									-- [mapActionCode]
		,NULL									-- [mapErrorCode]
		,NULL									-- [ClientGroupID]
		,NULL									-- [ClientKey]
		,U.CustomerID							-- [SubscriberID]
		,U.CustomerID							-- [MemberID]
		
		,NULL									-- [MemberGUID]
		,0										-- [TestFlag]
		,U.UserID								-- [LoginUserName]
		,IName.FirstName						-- [NameFirst]
		,NULL									-- [NameMiddle]
		,IName.LastName							-- [NameLast]
FROM basUser U
	INNER JOIN basIndividualName IName
		ON U.CustomerID = IName.CustomerID	
		AND U.mapJobID = IName.mapJobID
WHERE U.mapJobID = @intJobID
	AND U.UserID IN (SELECT DISTINCT UserID
					 FROM DataIOClaim C
					 WHERE C.mapJobID = @intJobID)
		 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

/*************************************************************************                            
 Move BAS data into the DataIOOverpaymentDetail table                            
*************************************************************************/                             
                            
SET  @varLogMsg = 'Move BAS data into the DataIOOverpaymentDetail table'                              
                            
INSERT INTO DataIOOverPaymentDetail                            
  ([mapJobID]
           ,[mapJobRunLogID]
           ,[mapDirectionFlag]
           ,[mapSystemID]
           ,[mapClientID]
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[ClaimID]
           ,[ReceivedOverpaymentDate]
           ,[Sequence]
           ,[ComponentCode]
           ,[BeginRowDate]
           ,[EndRowDate]
           ,[ComponentAmount]
           ,[ComponentBalanceAmount]
           ,[Jurisdiction]
           ,[JurisdictionType]
           ,[ReceivedDate]
           ,[ExtractDate])                         
SELECT DISTINCT @intJobID        -- [mapJobID]                            
  ,@intJobRunLogID      -- [mapJobRunLogID]                            
  ,@intDirectionFlag      -- [mapDirectionFlag]                            
  ,@intSystemID       -- [mapSystemID]                            
  ,@intClientID       -- [mapClientID]                            
  ,NULL         -- [mapRecordType]                            
  ,NULL         -- [mapActionCode]                            
  ,NULL         -- [mapErrorCode]                            
	  ,[ClaimID]
      ,[ReceivedOverpaymentDate]
      ,[Sequence]
      ,[ComponentCode]
      ,[BeginRowDate]
      ,[EndRowDate]
      ,[ComponentAmount]
      ,[ComponentBalanceAmount]
      ,[Jurisdiction]
      ,[JurisdictionType]
      ,[ReceivedDate]
      ,[ExtractDate]                         
FROM basOverpaymentDetail C    
where C.mapJobID = @intJobID    
AND DATEADD(dd, DATEDIFF(dd, 0, C.BeginRowDate), 0)  <= @runDate AND C.EndRowDate >= @runDate                             
                    
INSERT INTO DataIOOverPaymentDetail                            
  ([mapJobID]
           ,[mapJobRunLogID]
           ,[mapDirectionFlag]
           ,[mapSystemID]
           ,[mapClientID]
           ,[mapRecordType]
           ,[mapActionCode]
           ,[mapErrorCode]
           ,[ClaimID]
           ,[ReceivedOverpaymentDate]
           ,[Sequence]
           ,[ComponentCode]
           ,[BeginRowDate]
           ,[EndRowDate]
           ,[ComponentAmount]
           ,[ComponentBalanceAmount]
           ,[Jurisdiction]
           ,[JurisdictionType]
           ,[ReceivedDate]
           ,[ExtractDate])                         
SELECT DISTINCT @intJobID        -- [mapJobID]                            
  ,@intJobRunLogID      -- [mapJobRunLogID]                            
  ,0      -- [mapDirectionFlag]                            
  ,@intSystemID       -- [mapSystemID]                            
  ,@intClientID       -- [mapClientID]                            
  ,NULL         -- [mapRecordType]                            
  ,NULL         -- [mapActionCode]                            
  ,NULL         -- [mapErrorCode]                            
	  ,[ClaimID]
      ,[ReceivedOverpaymentDate]
      ,[Sequence]
      ,[ComponentCode]
      ,[BeginRowDate]
      ,[EndRowDate]
      ,[ComponentAmount]
      ,[ComponentBalanceAmount]
      ,[Jurisdiction]
      ,[JurisdictionType]
      ,[ReceivedDate]
      ,[ExtractDate]                         
FROM basOverpaymentDetail C    
where C.mapJobID = @intJobID    
AND DATEADD(dd, DATEDIFF(dd, 0, C.BeginRowDate), 0)  <= @runDate AND C.EndRowDate >= @runDate                             

                               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                             

 

/************************************************************************* 
 Move Record 8 data into the dwMapRecord8 table 
*************************************************************************/ 
	Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table' 

	Select @CustomerIdentifier = SourceExternalID
	From mapEmployers me
	Inner Join mapJobs mj
		On me.mapEmployersID = mj.mapEmployersID
	Where mj.mapJobsID = @intJobID
	 
	Insert Into dwMapRecord8 (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		mapErrorCode, 
		CustomerIdentifier, 
		EmployeeIdentifier, 
		CompanyCode, 
		RowBeginDate, 
		RowBeginTime, 
		AccountingCode, 
		AccountingDescriptionText, 
		AverageMICPEarningsAmount, 
		BillingPropertyIdentifier, 
		ChoiceCode, 
		CommissionIndicator, 
		ComponentCode, 
		CostCenterCode, 
		DepartmentCode, 
		DepartmentLocationText, 
		DivisionIdentifier, 
		DivisionName, 
		EmployeeTypeCode, 
		EthnicGroupCode, 
		FullTimePartTimeCode, 
		FunctionalAreaDescriptionText, 
		GradeCode, 
		GrossBenefitAmount, 
		HighestEducationLevelCode, 
		HumanResourcesGeographicLocationCode, 
		HumanResourcesRepName, 
		LastIncreaseDate, 
		LobIdentifier, 
		LocationCode, 
		ManagerElectronicAddressText, 
		ManagerIdentifier, 
		ManagerName, 
		ManagerPhoneNumberText, 
		NetPayableAmount, 
		OccupationCode, 
		OrganizationGroupIdentifier, 
		PayFrequencyCode, 
		PayGroupIdentifier, 
		PhoneNumberText, 
		PayrollEmployeeIdentifier, 
		PlanCode, 
		PositionEntryCode, 
		ProfessionalExperienceDate, 
		SectorCode, 
		SubscriberIdentifier, 
		SupervisorIdentifier, 
		TaxLocationDescriptionText, 
		TerminationCode, 
		TerminationDescriptionText, 
		WagePeriodIdentifier, 
		WageRate, 
		WalkerFunctionalAreaAddress, 
		WBSCode, 
		WorkersCompensationLocationCode, 
		DepartmentDescriptionText, 
		DivisionCode, 
		JobCode, 
		JobDescriptionText, 
		WarehouseActionCode, 
		WarehouseCurrentRowIndicator, 
		WarehouseLoadTimestamp, 
		AccidentStateCode, 
		CaseNumberIdentifier, 
		DiagnosisConditionDescriptionText, 
		ElectronicAddressText, 
		FacilityCode, 
		FaxNumberText, 
		FirstOfficeVisitDate, 
		HomePhoneNumberText, 
		LastHireDate, 
		LastWorkedDate, 
		LeaveStartDate, 
		MedicalCategoryDescriptionText, 
		MiddleInitialName, 
		NextTreatmentDate, 
		ProviderCityName, 
		ProviderFaxNumberText, 
		ProviderFirstGivenName, 
		ProviderLastName, 
		ProviderMiddleInitialName, 
		ProviderPhoneNumberText, 
		ProviderPostalCode, 
		ProviderStateCode, 
		SupervisorName, 
		SupervisorPhoneNumberText, 
		TaxpayerIdentifier, 
		TaxpayerTypeCode, 
		WorkPhoneNumberText, 
		WorkedHoursQuantity, 
		AnnualSalaryAmount, 
		CityName, 
		EmployeeAdjustedHireDate, 
		EmployeeBirthDate, 
		EmployeeGEnderCode, 
		EmployeeOriginalHireDate, 
		EmployeeStatusCode, 
		FirstGivenName, 
		FirstLineAddress, 
		LastName, 
		LastPayIncreaseDate, 
		MaritalStatusCode, 
		MedicalPlanCode, 
		OriginalBenefitDate, 
		PayRate, 
		PostalCode, 
		ProcessLevelCode, 
		SalaryClassIdentifier, 
		SecondLineAddress, 
		StateCode, 
		STDPlanCode, 
		STDStartDate, 
		WorkStateCode, 
		FICATaxableIdentifier, 
		FullTimeEquivalentQuantity, 
		HighCompensationIndicator,
		FTE) 
	Select mapDataChangeDate, 
		@intJobID, 
		mapJobRunLogID, 
		1, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		mapActionCode, 
		NULL, 
		CustomerIdentifier, 
		EmployeeIdentifier, 
		CompanyCode, 
		RowBeginDate, 
		RowBeginTime, 
		AccountingCode, 
		AccountingDescriptionText, 
		AverageMICPEarningsAmount, 
		BillingPropertyIdentifier, 
		ChoiceCode, 
		CommissionIndicator, 
		ComponentCode, 
		CostCenterCode, 
		DepartmentCode, 
		DepartmentLocationText, 
		DivisionIdentifier, 
		DivisionName, 
		EmployeeTypeCode, 
		EthnicGroupCode, 
		FullTimePartTimeCode, 
		FunctionalAreaDescriptionText, 
		GradeCode, 
		GrossBenefitAmount, 
		HighestEducationLevelCode, 
		HumanResourcesGeographicLocationCode, 
		HumanResourcesRepName, 
		LastIncreaseDate, 
		LobIdentifier, 
		LocationCode, 
		ManagerElectronicAddressText, 
		ManagerIdentifier, 
		ManagerName, 
		ManagerPhoneNumberText, 
		NetPayableAmount, 
		OccupationCode, 
		OrganizationGroupIdentifier, 
		PayFrequencyCode, 
		PayGroupIdentifier, 
		PhoneNumberText, 
		PayrollEmployeeIdentifier, 
		PlanCode, 
		PositionEntryCode, 
		ProfessionalExperienceDate, 
		SectorCode, 
		SubscriberIdentifier, 
		SupervisorIdentifier, 
		TaxLocationDescriptionText, 
		TerminationCode, 
		TerminationDescriptionText, 
		WagePeriodIdentifier, 
		WageRate, 
		WalkerFunctionalAreaAddress, 
		WBSCode, 
		WorkersCompensationLocationCode, 
		DepartmentDescriptionText, 
		DivisionCode, 
		JobCode, 
		JobDescriptionText, 
		WarehouseActionCode, 
		WarehouseCurrentRowIndicator, 
		WarehouseLoadTimestamp, 
		AccidentStateCode, 
		CaseNumberIdentifier, 
		DiagnosisConditionDescriptionText, 
		ElectronicAddressText, 
		FacilityCode, 
		FaxNumberText, 
		FirstOfficeVisitDate, 
		HomePhoneNumberText, 
		LastHireDate, 
		LastWorkedDate, 
		LeaveStartDate, 
		MedicalCategoryDescriptionText, 
		MiddleInitialName, 
		NextTreatmentDate, 
		ProviderCityName, 
		ProviderFaxNumberText, 
		ProviderFirstGivenName, 
		ProviderLastName, 
		ProviderMiddleInitialName, 
		ProviderPhoneNumberText, 
		ProviderPostalCode, 
		ProviderStateCode, 
		SupervisorName, 
		SupervisorPhoneNumberText, 
		TaxpayerIdentifier, 
		TaxpayerTypeCode, 
		WorkPhoneNumberText, 
		WorkedHoursQuantity, 
		AnnualSalaryAmount, 
		CityName, 
		EmployeeAdjustedHireDate, 
		EmployeeBirthDate, 
		EmployeeGEnderCode, 
		EmployeeOriginalHireDate, 
		EmployeeStatusCode, 
		FirstGivenName, 
		FirstLineAddress, 
		LastName, 
		LastPayIncreaseDate, 
		MaritalStatusCode, 
		MedicalPlanCode, 
		OriginalBenefitDate, 
		PayRate, 
		PostalCode, 
		ProcessLevelCode, 
		SalaryClassIdentifier, 
		SecondLineAddress, 
		StateCode, 
		STDPlanCode, 
		STDStartDate, 
		WorkStateCode, 
		FICATaxableIdentifier, 
		FullTimeEquivalentQuantity, 
		HighCompensationIndicator,
		FTE 
	From dwMapRecord8ArchiveHistory R8
	Where R8.mapArchiveIsCurrent = 1 
		And R8.CustomerIdentifier = @CustomerIdentifier
		And R8.mapDataChangeDate = (Select Top 1 R.mapDataChangeDate From dwMapRecord8ArchiveHistory R
									Where R.mapArchiveIsCurrent = 1 
										And R.CustomerIdentifier = @CustomerIdentifier
										And R.TaxpayerIdentifier = R8.TaxpayerIdentifier
										and R.EmployeeIdentifier = R8.EmployeeIdentifier
									Order By R.mapDataChangeDate Desc)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 


	
RETURN  
  
ERRORHANDLER:  
 	--Get the SP Name
	SELECT	@varSPName = object_name(@@PROCID)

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
End	


go
dba.stagetodbo
go
