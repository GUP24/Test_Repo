CREATE PROCEDURE stage.sp_DataIO_Move_BAS_to_DataIO_PartnersHealthcareWaiver_232            
       (              
        @intClientID  int,              
        @intJobID    int,              
        @intSystemID  int,              
        @intDirectionFlag int              
       )                      
AS    
/******************************************************************              
Purpose : This Proc will populate the DataIO table(s).            
              
Table(s): DataIOMember            
     
   DataIOClaimPayment          
   DataIOClaimPaymentDetail            
   DataIOClaimStatus            
   DataIOLTDClaimCoverage    
   DataIOSTDClaimCoverage
   DataIOPolicyDivision   
   DataIOIndividualAgreement     
   DataIOClaimantInfo
 DataIOInsuredClaimInfo 
                 
Inputs  :   mapClientID              
   mapJobID              
   mapSystemID              
   mapDirectionFlag              
                
Returns :   None              
              
Authors :	Larry Huse 6/6/18 - TASK0245227
              
History:         
Notes:              

--EXEC DBA.StageToDbo               
*******************************************************************/              
              
DECLARE @intError   int              
DECLARE @varMessage   varchar(2000)              
DECLARE @varSPName   varchar(100)              
DECLARE @varLogMsg   varchar(255)            
DECLARE @varDWGroupID  varchar(20)            
DECLARE @varClientGroupID varchar(20)            
            
DECLARE @intJobRunLogID  int              
DECLARE @vcRegValue   varchar(255)              
            
DECLARE @dteCurrentDate DATETIME            
declare @BasRunDate datetime

--DECLARE @dtePayrollBeginDate DATETIME            
--DECLARE @dtePayrollEndDate DATETIME            
      
--------------------------------------------------------------------------------------------      
--QC:196010               
Declare @RunDate   DateTime        
--------------------------------------------------------------------------------------------         
               
SET  @varSPName = object_name(@@procid)           
            
SET DATEFORMAT MDY  
  
BEGIN TRY       
                   
/******************************************************************              
  Get JobRunLogID              
*******************************************************************/              
          
EXEC sp_mapGetDBRegValue @intClientID,               
       @intJobID,               
       'CurrentJobRunLogID',              
       @vcRegValue OUTPUT              
                     
SET  @intJobRunLogID = @vcRegValue              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg               
                          
--------------------------------------------------------------------------------------------       
--QC:196010 - added logic to handle setting JobRunDate in the Job Registery      
/******************************************************************        
 Set Prior Weekly Pay Period Dates -> Previous Friday - Thurday      
*******************************************************************/         
Set @varLogMsg = 'Get Pay Period Dates.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'JobRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @runDate = Convert (DateTime, convert(varchar(20),getdate(),112))      
 End        
Else        
 Begin        
  Set @runDate = Convert (DateTime, @vcRegValue)      
        
 End        
        
Set @vcRegValue = Null        
      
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

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

select @varLogMsg = @varLogMsg + ':' + convert(varchar(30),@BasRunDate,20)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   

--------------------------------------------------------------------------------------------                   


/*************************************************************************
 Create Temp Table with ClaimIDs and ClaimantCustomerIDs
*************************************************************************/ 

SET	@varLogMsg = 'Create Temp Table with ClaimIDs and ClaimantCustomerIDs'

SELECT DISTINCT IA.ClaimantCustomerID, IA.ClaimID, CP.ClaimPaymentID INTO #t
FROM basIndividualAgreement_232 IA
	INNER JOIN basClaim_232 C
		ON IA.ClaimID = C.ClaimID
		AND IA.mapJobID = C.mapJobID
	INNER JOIN basClaimStatus_232 CS
		ON IA.ClaimID = CS.ClaimID
		AND IA.mapJobID = CS.mapJobID
	INNER JOIN carOCIBASClaimStatusMapping M
		ON M.BASEventCode = CS.ClaimStatusEventCode
		AND M.BASTypeCode = CS.ClaimStatusTypeCode
		AND M.BASReasonCode = CS.ClaimStatusReasonCode	
	INNER JOIN mapJobBASPolicy P
		ON IA.PolicyID = P.basPolicyID
		AND IA.mapJobID = P.mapJobID
	left JOIN basClaimPayment_232 CP
		ON IA.ClaimID = CP.ClaimID
		AND IA.mapJobID = CP.mapJobID		
	--Inner Join basClaimantInfo CI
	--	ON CI.mapClientID = IA.mapClientID 
	--	and CI.mapJobID = IA.mapJobID 
	--	and CI.ClaimID = IA.ClaimID 
WHERE IA.mapJobID = @intJobID
			
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg		

CREATE NONCLUSTERED INDEX ix_t_ClaimID_ClaimantCustomerID
ON #t ([ClaimID])
INCLUDE ([ClaimantCustomerID])

             
/*************************************************************************
 Move BAS data into the DataIOIndividualAgreement table
*************************************************************************/ 

SET  @varLogMsg = 'Move BAS data into the DataIOIndividualAgreement_232 table'  

INSERT INTO	DataIOIndividualAgreement_232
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
FROM basIndividualAgreement_232 I
	INNER JOIN #t Tmp
		ON I.ClaimID = Tmp.ClaimID
		AND I.ClaimantCustomerID = Tmp.ClaimantCustomerID
WHERE I.mapJobId = @intJobID
  and I.BeginRowDate   <= @BasRunDate
  and i.EndRowDate >= @BasRunDate       
	
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/************************************************************************* 
 Move BAS data Into the DataIOInsuredClaimInfo table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOInsuredClaimInfo_232 table' 
 
Insert Into DataIOInsuredClaimInfo_232 (
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
	mapRecordType,
	mapActionCode,
	mapErrorCode,
	ClientGroupID,
	ClientKey,
	SubscriberID,
	MemberID,
	ClaimID,
	BeginRowDate,
	EndRowDate,
	EmployeeCustomerID,
	EmployeeHireDate,
	RetireeIndicatorCode,
	EmployeeID,
	RowCreateDate,
	UserCreateID,
	UserUpdateID,
	ExtractDate) 
Select
	@intJobID,				-- mapJobID 
	@intJobRunLogID,		-- mapJobRunLogID 
	@intDirectionFlag,		-- mapDirectionFlag 
	@intSystemID,			-- mapSystemID 
	@intClientID,			-- mapClientID 
	Null,					-- mapRecordType 
	Null,					-- mapActionCode 
	Null,					-- mapErrorCode 
	Null,					-- ClientGroupID 
	Null,					-- ClientKey 
	IA.ClaimantCustomerID,	-- SubscriberID 
	IA.ClaimantCustomerID,	-- MemberID 
	I.ClaimID,				-- ClaimID 
	I.BeginRowDate,			-- BeginRowDate 
	I.EndRowDate,			-- EndRowDate 
	I.EmployeeCustomerID,	-- EmployeeCustomerID 
	I.EmployeeHireDate,		-- EmployeeHireDate 
	I.RetireeIndicatorCode,	-- RetireeIndicatorCode 
	I.EmployeeID,			-- EmployeeID 
	I.RowCreateDate,		-- RowCreateDate 
	I.UserCreateID,			-- UserCreateID 
	I.UserUpdateID,			-- UserUpdateID 
	I.ExtractDate			-- ExtractDate 
From basInsuredClaimInfo_232 I 
Inner Join basIndividualAgreement_232 IA 
	On	I.ClaimID = IA.ClaimID 
	And I.mapJobID = IA.mapJobID 
Where	I.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 



/*************************************************************************            
 Move BAS data into the DataIOMember table            
*************************************************************************/             
SET  @varLogMsg = 'Move BAS data into the DataIOMember_232 table'          
            
INSERT INTO DataIOMember_232            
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
SELECT DISTINCT @intJobID        -- [mapJobID]            
  ,@intJobRunLogID      -- [mapJobRunLogID]            
  ,@intDirectionFlag      -- [mapDirectionFlag]            
  ,@intSystemID       -- [mapSystemID]            
  ,@intClientID       -- [mapClientID]            
  ,'ME'         -- [mapRecordType]            
  ,NULL         -- [mapActionCode]            
  ,NULL         -- [mapErrorCode]            
  ,NULL         -- [ClientGroupID]            
  ,NULL         -- [ClientKey]            
  ,Individual.CustomerID     -- [SubscriberID]            
  ,Individual.CustomerID     -- [MemberID]            
              
  ,NULL         -- [MemberGUID]            
  ,0          -- [TestFlag]            
  ,'E'         -- [RelationCode]            
  ,TaxPayer.TaxPayerID     -- [SSN]            
  ,NULL         -- [DependentOrder]            
  ,NULL         -- [BeneficiaryCode]            
  ,NULL         -- [VerificationFlag]            
  ,NULL         -- [VerificationEffectiveDate]            
  ,NULL         -- [EmploymentStatusCode]            
  ,NULL         -- [EmploymentStatusEffectiveDate]            
  ,NULL         -- [MemberStatusCode]            
  ,NULL         -- [MemberStatusEffectiveDate]            
  ,NULL         -- [ClassCode]            
  ,NULL         -- [ClassEffectiveDate]            
  ,NULL         -- [LocationCode]            
  ,NULL         -- [LocationEffectiveDate]            
  ,NULL         -- [DepartmentCode]            
  ,NULL         -- [DepartmentEffectiveDate]            
  ,NULL         -- [JobTitleCode]            
  ,NULL         -- [JobTitleEffectiveDate]            
  ,NULL         -- [OccupationCode]            
  ,NULL         -- [HoursWorkedPerWeek]            
  ,NULL         -- [PayCycleCode]            
  ,NULL         -- [PayStatusCode]            
  ,NULL         -- [PayCheckFreq]            
  ,Individual.BirthDate     -- [BirthDate]            
  ,NULL    -- [BirthState]            
  ,NULL         -- [HireDate]            
  ,NULL         -- [RehireDate]            
  ,NULL         -- [AdjustedHireDate]            
  ,NULL         -- [TerminationDate]               
  ,NULL         -- [RetirementDate]               
  ,NULL         -- [LOABeginDate]            
  ,NULL         -- [LOAEndDate]            
  ,NULL         -- [LOAStatusCode]            
  ,NULL         -- [LOAPayStatusCode]            
  ,NULL         -- [LTDBeginDate]            
  ,NULL         -- [LTDEndDate]            
  ,Individual.DeathDate     -- [DeathDate]               
  ,NULL         -- [DisabledFlag]            
  ,NULL         -- [LoginUserName]            
  ,NULL         -- [LoginPassword]            
  ,Individual.GenderCode     -- [GenderCode]            
  ,NULL         -- [MaritalStatusCode]            
  ,IName.PrefixCode      -- [NamePrefix]            
  ,IName.FirstName      -- [NameFirst]            
  ,IName.MiddleName      -- [NameMiddle]            
  ,IName.LastName       -- [NameLast]            
  ,IName.SuffixText      -- [NameSuffix]            
  ,IAddress.FirstLineAddress    -- [Address1]            
  ,IAddress.SecondLineAddress    -- [Address2]            
  ,IAddress.CityName      -- [City]            
  ,IAddress.SecondaryJurisdictionCode  -- [State]            
  ,IAddress.PostalCode     -- [Zip]            
  ,IAddress.CountyCode     -- [County]            
  ,null         -- [Country]            
  ,NULL         -- [AddressEffectiveDate]            
  ,NULL         -- [OverrideEligibilityFlag]            
  ,NULL         -- [OverrideZip]            
  ,NULL         -- [OverrideState]            
  ,NULL         -- [HomePhone]            
  ,NULL         -- [CellPhone]            
  ,NULL         -- [WorkPhone]            
  ,NULL         -- [WorkPhoneExt]            
  ,NULL         -- [Fax]            
  ,NULL         -- [Email]            
FROM basIndividual_232 Individual            
 LEFT JOIN basIndividualName_232 IName            
  ON Individual.CustomerID = IName.CustomerID            
  AND Individual.mapJobId = IName.mapJobId            
 LEFT JOIN basIndividualAddress_232 IAddress            
  ON Individual.CustomerID = IAddress.CustomerID  AND  IAddress.LocationStatusCode='PMN'                
  AND Individual.mapJobId = IAddress.mapJobId            
 INNER JOIN basTaxPayerID_232 TaxPayer            
  ON Individual.CustomerID = TaxPayer.CustomerID            
  AND Individual.mapJobId = TaxPayer.mapJobId            
WHERE             
 Individual.mapJobID = @intJobID            
AND        
 Individual.BeginRowDate <= @BasRunDate AND Individual.EndRowDate >= @BasRunDate          
AND        
 IName.BeginRowDate <= @BasRunDate AND IName.EndRowDate >= @BasRunDate          
AND        
 IAddress.BeginRowDate <= @BasRunDate AND IAddress.EndRowDate >= @BasRunDate          
AND        
 TaxPayer.BeginRowDate <= @BasRunDate AND TaxPayer.EndRowDate >= @BasRunDate          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
        
/************************************************************************* 
 Move BAS data Into the DataIOClaimPhoneNumbers table 
*************************************************************************/ 
 
Set @varLogMsg = 'Move BAS data Into the DataIOClaimPhoneNumbers_232 table' 
 
Insert Into DataIOClaimPhoneNumbers_232 (
	[mapJobID]
        ,[mapJobRunLogID]
        ,[mapDirectionFlag]
        ,[mapSystemID]
        ,[mapClientID]
        ,[mapRecordType]
        ,[mapActionCode]
        ,[mapErrorCode]
        ,[ClaimID]
        ,[SSN]
        ,[AreaCode]
        ,[TelephoneNumber]
        ,[RowCreateDate]) 
Select
	@intJobID,					-- mapJobID 
	@intJobRunLogID,			-- mapJobRunLogID 
	@intDirectionFlag,			-- mapDirectionFlag 
	@intSystemID,				-- mapSystemID 
	@intClientID,				-- mapClientID 
	Null,						-- mapRecordType 
	Null,						-- mapActionCode 
	Null,						-- mapErrorCode 
    PH.[ClaimID],
    PH.[SSN],
    PH.[AreaCode],
    PH.[TelephoneNumber],
    PH.[RowCreateDate]
From basClaimPhoneNumbers_232 PH 
Inner Join basIndividualAgreement_232 I 
	On	PH.ClaimID = I.ClaimID 
	And PH.mapJobID = I.mapJobID 
Where	PH.mapJobId = @intJobID 
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 



/*************************************************************************            
 Move BAS data into the DataIOClaimPayment table            
*************************************************************************/             
            
SET  @varLogMsg = 'Move BAS data into the DataIOClaimPayment_232 table'              
            
INSERT INTO DataIOClaimPayment_232            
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
SELECT DISTINCT @intJobID        -- [mapJobID]            
  ,@intJobRunLogID      -- [mapJobRunLogID]            
  ,@intDirectionFlag      -- [mapDirectionFlag]            
  ,@intSystemID       -- [mapSystemID]            
  ,@intClientID       -- [mapClientID]            
  ,NULL         -- [mapRecordType]            
  ,NULL         -- [mapActionCode]            
  ,NULL         -- [mapErrorCode]            
  ,NULL         -- [ClientGroupID]            
  ,NULL         -- [ClientKey]            
  ,I.ClaimantCustomerID     -- [SubscriberID]            
  ,I.ClaimantCustomerID     -- [MemberID]             
              
  ,C.ClaimID                           -- [ClaimID]            
  ,C.ClaimPaymentID                    -- [ClaimPaymentID]            
  ,C.BeginRowDate                      -- [BeginRowDate]            
  ,C.EndRowDate                        -- [EndRowDate]            
  ,C.ClaimPaymentRecordCreateTimestamp -- [ClaimPaymentRecordCreateTimestamp]            
  ,C.ServiceTypeCode                   -- [ServiceTypeCode]            
  ,C.PaymentTypeCode                   -- [PaymentTypeCode]            
  ,C.PaymentScheduleUserID             -- [PaymentScheduleUserID]            
  ,C.ApproverUserID                    -- [ApproverUserID]            
  ,C.CompanyFundCode                   -- [CompanyFundCode]            
  ,C.CompanyFundBankID                 -- [CompanyFundBankID]            
  ,C.CompanyFundBankSequenceID         -- [CompanyFundBankSequenceID]            
  ,C.ClaimPaymentTransmissionMethodCode -- [ClaimPaymentTransmissionMethodCode]            
  ,C.DirectDepositCode                 -- [DirectDepositCode]            
  ,C.ClaimPaymentAmount                -- [ClaimPaymentAmount]            
  ,C.PayeeCustomerID                   -- [PayeeCustomerID]            
  ,C.PayeeInternalSequenceID           -- [PayeeInternalSequenceID]            
  ,C.RoutingMethodCode                 -- [RoutingMethodCode]            
  ,C.ReissueCode                       -- [ReissueCode]            
  ,C.PaymentPeriodBeginDate            -- [PaymentPeriodBeginDate]            
  ,C.PaymentPeriodEndDate              -- [PaymentPeriodEndDate]            
  ,C.ClaimPaymentDisplayID             -- [ClaimPaymentDisplayID]            
  ,C.PolicyFICAMatchIndicatorCode      -- [PolicyFICAMatchIndicatorCode]            
  ,C.AlternateFundingTypeCode          -- [AlternateFundingTypeCode]            
  ,C.CheckDate                         -- [CheckDate]            
  ,C.ExtractDate                       -- [ExtractDate]            
FROM basClaimPayment_232 C            
 INNER JOIN basIndividualAgreement_232 I            
  ON C.ClaimID = I.ClaimID            
  AND C.mapJobID = I.mapJobID            
WHERE            
 C.mapJobId = @intJobID            
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate         
AND        
 I.BeginRowDate  <= @BasRunDate AND I.EndRowDate >= @BasRunDate         
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
         
/*************************************************************************            
 Move BAS data into the DataIOClaimPaymentDetail table            
*************************************************************************/             
            
SET  @varLogMsg = 'Move BAS data into the DataIOClaimPaymentDetail_232 table'              
            
INSERT INTO DataIOClaimPaymentDetail_232            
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
SELECT  DISTINCT @intJobID        -- [mapJobID]            
  ,@intJobRunLogID      -- [mapJobRunLogID]            
  ,@intDirectionFlag      -- [mapDirectionFlag]            
  ,@intSystemID       -- [mapSystemID]            
  ,@intClientID       -- [mapClientID]            
  ,NULL         -- [mapRecordType]            
  ,NULL         -- [mapActionCode]            
  ,NULL         -- [mapErrorCode]            
  ,NULL         -- [ClientGroupID]            
  ,NULL         -- [ClientKey]            
  ,I.ClaimantCustomerID     -- [SubscriberID]            
  ,I.ClaimantCustomerID     -- [MemberID]                     
  ,C.ClaimID                           -- [ClaimID]            
  ,C.ClaimPaymentID                    -- [ClaimPaymentID]            
  ,C.BeginRowDate                      -- [BeginRowDate]            
  ,C.EndRowDate                        -- [EndRowDate]            
  ,C.ComponentCode                     -- [ComponentCode]            
  ,C.BeginDate                         -- [BeginDate]            
  ,C.SecondaryJurisdictionCode         -- [SecondaryJurisdictionCode]            
  ,C.SecondaryJurisdictionTypeCode     -- [SecondaryJurisdictionTypeCode]            
  ,C.EndDate                           -- [EndDate]            
  ,C.ComponentAmount                   -- [ComponentAmount]            
  ,C.AdvisetoPayServiceBenefitPercent  -- [AdvisetoPayServiceBenefitPercent]            
  ,C.EOBTextID                         -- [EOBTextID]            
  ,C.ExtractDate                       -- [ExtractDate]            
FROM basClaimPaymentDetail_232 C            
INNER JOIN basIndividualAgreement_232 I            
  ON C.ClaimID = I.ClaimID  AND C.mapJobID = I.mapJobID            
INNER JOIN DataIOClaimPayment_232 CP  
  ON C.ClaimPaymentID = CP.ClaimPaymentID AND C.mapJobID = CP.mapJobID            
WHERE            
 C.mapJobId = @intJobID            
AND   
 C.ComponentCode='NPP'    
AND        
 I.BeginRowDate  <= @BasRunDate AND I.EndRowDate >= @BasRunDate                      
        
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
       
/*************************************************************************            
 Move BAS data into the DataIOClaimStatus table            
*************************************************************************/             
            
SET  @varLogMsg = 'Move BAS data into the DataIOClaimStatus_232 table'            
            
INSERT INTO DataIOClaimStatus_232            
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
SELECT DISTINCT @intJobID        -- [mapJobID]            
  ,@intJobRunLogID      -- [mapJobRunLogID]            
  ,@intDirectionFlag      -- [mapDirectionFlag]            
  ,@intSystemID       -- [mapSystemID]            
  ,@intClientID       -- [mapClientID]            
  ,NULL         -- [mapRecordType]            
  ,NULL         -- [mapActionCode]            
  ,NULL         -- [mapErrorCode]            
  ,NULL         -- [ClientGroupID]            
  ,NULL         -- [ClientKey]            
  ,I.ClaimantCustomerID     -- [SubscriberID]            
  ,I.ClaimantCustomerID     -- [MemberID]             
              
  ,C.ClaimID                           -- [ClaimID]            
  ,C.BeginRowDate                      -- [BeginRowDate]            
  ,C.EndRowDate                        -- [EndRowDate]            
  ,C.RowCreateDate                     -- [RowCreateDate]            
  ,C.UserCreateID                      -- [UserCreateID]            
  ,C.UserUpdateID                      -- [UserUpdateID]            
  ,C.UserGroupID                       -- [UserGroupID]            
  ,C.ClaimStatusEventCode              -- [ClaimStatusEventCode]            
  ,C.ClaimStatusTypeCode               -- [ClaimStatusTypeCode]            
  ,C.ClaimStatusReasonCode             -- [ClaimStatusReasonCode]            
  ,C.ClaimStatusEffectiveDate          -- [ClaimStatusEffectiveDate]            
  ,C.ExtractDate                       -- [ExtractDate]            
FROM basClaimStatus_232 C            
 INNER JOIN basIndividualAgreement_232 I            
  ON C.ClaimID = I.ClaimID            
  AND C.mapJobID = I.mapJobID     
WHERE            
 C.mapJobId = @intJobID            
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate                      

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
 
/*************************************************************************            
 Move BAS data into the DataIOLTDClaimCoverage table            
*************************************************************************/             
            
SET  @varLogMsg = 'Move BAS data into the DataIOLTDClaimCoverage_232 table'            
            
INSERT INTO DataIOLTDClaimCoverage_232            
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
  ,C.ClaimantCustomerID     -- [SubscriberID]            
  ,C.ClaimantCustomerID     -- [MemberID]             
              
  ,C.ClaimID                           -- [ClaimID]            
  ,C.BeginRowDate                      -- [BeginRowDate]            
  ,C.EndRowDate                        -- [EndRowDate]            
  ,C.RowCreateDate                     -- [RowCreateDate]            
  ,C.UserCreateID                      -- [UserCreateID]            
  ,C.UserUpdateID                      -- [UserUpdateID]            
  ,C.InvalidReasonCode                 -- [InvalidReasonCode]            
  ,C.ClaimantCustomerID                -- [ClaimantCustomerID]            
  ,C.PlanEarningsAmount                -- [PlanEarningsAmount]            
  ,C.EarningsFrequencyModeCode         -- [EarningsFrequencyModeCode]            
  ,C.RetirementPriorYearContributionAmount-- [RetirementPriorYearContributionAmount]            
  ,C.EmployeeAlterTaxContributionPercent -- [EmployeeAlterTaxContributionPercent]            
  ,C.EmployeeAlterTaxOverrideCode      -- [EmployeeAlterTaxOverrideCode]            
  ,C.PlanEliminationQuantity           -- [PlanEliminationQuantity]            
  ,C.PlanEliminationModeCode           -- [PlanEliminationModeCode]            
  ,C.PlanEliminationPeriodEndDate      -- [PlanEliminationPeriodEndDate]            
  ,C.PlanDefinitionDisabilityTransitionDate-- [PlanDefinitionDisabilityTransitionDate]            
  ,C.PlanMaximumDurationQuantity       -- [PlanMaximumDurationQuantity]            
  ,C.PlanMaximumDurationModeCode       -- [PlanMaximumDurationModeCode]            
  ,C.PlanMaximumDurationDate           -- [PlanMaximumDurationDate]            
  ,C.DurationBasisCode                 -- [DurationBasisCode]            
  ,C.MonthEndAdjustmentCode            -- [MonthEndAdjustmentCode]            
  ,C.InterimPlanDurationDate           -- [InterimPlanDurationDate]            
,C.PlanBasicBenefitAmount            -- [PlanBasicBenefitAmount]            
  ,C.PlanMinimumBenefitAmount          -- [PlanMinimumBenefitAmount]            
  ,C.PlanPensionBenefitAmount          -- [PlanPensionBenefitAmount]            
  ,C.RiderTypeCode                     -- [RiderTypeCode]            
  ,C.UserMaximumDurationModeCode       -- [UserMaximumDurationModeCode]            
  ,C.UserEliminationDayQuantity        -- [UserEliminationDayQuantity]            
  ,C.UserEliminationPeriodEndDate      -- [UserEliminationPeriodEndDate]            
  ,C.UserDefinitionDisabilityTransitionDate-- [UserDefinitionDisabilityTransitionDate]            
  ,C.UserMaximumDurationQuantity       -- [UserMaximumDurationQuantity]            
  ,C.UserMaximumDurationDayQuantity    -- [UserMaximumDurationDayQuantity]            
  ,C.UserMaximumDurationDate           -- [UserMaximumDurationDate]            
  ,C.CGFSBenefitPercent                -- [CGFSBenefitPercent]            
  ,C.WorkWeekQuantity               -- [WorkWeekQuantity]            
  ,C.MonthlyBasisCode                  -- [MonthlyBasisCode]            
  ,C.ClaimPayFrequencyCode             -- [ClaimPayFrequencyCode]            
  ,C.PlanDurationRemainderQuantity     -- [PlanDurationRemainderQuantity]            
  ,C.PlanDurationRemainderModeCode     -- [PlanDurationRemainderModeCode]            
  ,C.ExtractDate                       -- [ExtractDate]            
FROM basLTDClaimCoverage_232 C            
WHERE            
 C.mapJobId = @intJobID          
AND        
 C.BeginRowDate  <= @BasRunDate AND C.EndRowDate >= @BasRunDate   
AND  
 ISNULL(DATEADD(DAY,1,C.UserEliminationPeriodEndDate),C.PlanEliminationPeriodEndDate) <=@BasRunDate    
--AND    
-- EXISTS (Select TOP 1 * FROM basClaimStatus WHERE ClaimStatusTypeCode='PAYINP' AND ClaimId = C.ClaimID AND BeginRowDate  <= @BasRunDate  )            
               
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR             
      
 
 /************************************************************************* 
 Move BAS data into the DataIOTCSDemo table 
*************************************************************************/ 
 
SET  @varLogMsg = 'Move BAS data into the DataIOTCSDemo_232 table' 
 
INSERT INTO DataIOTCSDemo_232 ( 
 mapJobID, 
 mapJobRunLogID, 
 mapDirectionFlag, 
 mapSystemID, 
 mapClientID, 
 mapRecordType, 
 mapActionCode, 
 mapErrorCode, 
 RecordType, 
 CustomerNumber, 
 EmployeeID, 
 EmployeeIDType, 
 EmployeeLastName, 
 EmployeeFirstName, 
 EmployeeMiddleName, 
 StreetAddress1, 
 StreetAddress2, 
 StreetAddress3, 
 City, 
 ResidenceStateProvince,            PostalCode, 
 CountryCode, 
 WorkStateProvince, 
 DateofBirth, 
 Gender, 
 MaritalStatus, 
 Occupation, 
 HireDate, 
 OriginalHireDate, 
 EmploymentTerminationDate, 
 EmploymentStatus, 
 WeeklyScheduledWorkHours, 
 DateofLastSalaryChange, 
 AccommodatesRestrictions, 
 SickPayHours, 
 EmployeeTaxpayerID 
) SELECT DISTINCT 
 @intJobID, 
 @intJobRunLogID, 
 @intDirectionFlag, 
 @intSystemID, 
 @intClientID, 
 NULL, 
 NULL, 
 NULL, 
 '02', 
 I.CustomerNumber, 
 I.EmployeeID, 
 I.EmployeeIdentifierTypeCode, 
 I.LastName, 
 I.FirstName, 
 I.MiddleName, 
 I.FirstLineAddress, 
 I.SecondLineAddress, 
 I.ThirdLineAddress, 
 I.CityName, 
 I.SecondaryJurisdictionCode, 
 I.PostalCode, 
 I.CountryCode, 
 I.WorkLocationJurisdictionCode, 
 I.BirthDate, 
 I.GenderCode, 
 I.MaritalStatusCode, 
 I.JobTitleText, 
 I.EmployHireDate, 
 I.OriginalHireDate, 
 I.EmployTerminationDate, 
 I.EmployStatusCode, 
 I.WorkWeekScheduledHourQuantity, 
 I.LastEarningChangeDate, 
 I.AccomodateRestrictionLimitCode, 
 I.AccomodateSickPayHourQuantity, 
 I.TaxpayerID 
FROM tcsIndividualInfo_232 I 
 INNER JOIN basTaxPayerID_232 T 
  ON I.mapJobID = T.mapJobID 
  AND I.TaxpayerID = REPLACE(T.TaxpayerID, '-', '') 
WHERE I.mapJobID = @intJobID 
AND I.WarehouseActionCode <> 'D' 
 
 
 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR 

	/*************************************************************************    
	 Move BAS data Into the DataIOSTDClaimCoverage table    
	*************************************************************************/     
	    
	Set  @varLogMsg = 'Move BAS data Into the DataIOSTDClaimCoverage_232 table'    
	    
	Insert  Into DataIOSTDClaimCoverage_232 (
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		mapRecordType,
		mapActionCode,
		mapErrorCode,
		ClientGroupID,
		ClientKey,
		SubscriberID,
		MemberID,
		ClaimID,
		BeginRowDate,
		EndRowDate,
		RowCreateDate,
		UserCreateID,
		UserUpdateID,
		InvalidReasonCode,
		ClaimantCustomerID,
		PlanEarningsAmount,
		EarningsFrequencyModeCode,
		EmployeeAlterTaxContributionPercent,
		EmployeeAlterTaxOverrideCode,
		PlanEliminationQuantity,
		PlanEliminationModeCode,
		PlanEliminationPeriodEndDate,
		DurationBasisCode,
		PlanMaximumDurationQuantity,
		PlanMaximumDurationModeCode,
		PlanMaximumDurationDate,
		PlanBasicBenefitAmount,
		PlanMinimumBenefitAmount,
		UserEliminationDayQuantity,
		UserEliminationPeriodEndDate,
		UserMaximumDurationQuantity,
		UserMaximumDurationModeCode,
		UserMaximumDurationDayQuantity,
		UserMaximumDurationDate,
		CGFSBenefitPercent,
		WorkWeekQuantity,
		MonthlyBasisCode,
		ClaimPayFrequencyCode,
		ExtractDate)
	Select
		@intJobID,								--mapJobID
		@intJobRunLogID,						--mapJobRunLogID
		@intDirectionFlag,						--mapDirectionFlag
		@intSystemID,							--mapSystemID
		@intClientID,							--mapClientID
		Null,									--mapRecordType
		Null,									--mapActionCode
		Null,									--mapErrorCode
		Null,									--ClientGroupID
		Null,									--ClientKey
		C.ClaimantCustomerID,					--SubscriberID
		C.ClaimantCustomerID,					--MemberID
		C.ClaimID,								--ClaimID
		C.BeginRowDate,							--BeginRowDate
		C.EndRowDate,							--EndRowDate
		C.RowCreateDate,						--RowCreateDate
		C.UserCreateID,							--UserCreateID
		C.UserUpdateID,							--UserUpdateID
		C.InvalidReasonCode,					--InvalidReasonCode
		C.ClaimantCustomerID,					--ClaimantCustomerID
		C.PlanEarningsAmount,					--PlanEarningsAmount
		C.EarningsFrequencyModeCode,			--EarningsFrequencyModeCode
		C.EmployeeAlterTaxContributionPercent,	--EmployeeAlterTaxContributionPercent
		C.EmployeeAlterTaxOverrideCode,			--EmployeeAlterTaxOverrideCode
		C.PlanEliminationQuantity,				--PlanEliminationQuantity
		C.PlanEliminationModeCode,				--PlanEliminationModeCode
		C.PlanEliminationPeriodEndDate,			--PlanEliminationPeriodEndDate
		C.DurationBasisCode,					--DurationBasisCode
		C.PlanMaximumDurationQuantity,			--PlanMaximumDurationQuantity
		C.PlanMaximumDurationModeCode,			--PlanMaximumDurationModeCode
		C.PlanMaximumDurationDate,				--PlanMaximumDurationDate
		C.PlanBasicBenefitAmount,				--PlanBasicBenefitAmount
		C.PlanMinimumBenefitAmount,				--PlanMinimumBenefitAmount
		C.UserEliminationDayQuantity,			--UserEliminationDayQuantity
		C.UserEliminationPeriodEndDate,			--UserEliminationPeriodEndDate
		C.UserMaximumDurationQuantity,			--UserMaximumDurationQuantity
		C.UserMaximumDurationModeCode,			--UserMaximumDurationModeCode
		C.UserMaximumDurationDayQuantity,		--UserMaximumDurationDayQuantity
		C.UserMaximumDurationDate,				--UserMaximumDurationDate
		C.CGFSBenefitPercent,					--CGFSBenefitPercent
		C.WorkWeekQuantity,						--WorkWeekQuantity
		C.MonthlyBasisCode,						--MonthlyBasisCode
		C.ClaimPayFrequencyCode,				--ClaimPayFrequencyCode
		C.ExtractDate							--ExtractDate
	From basSTDClaimCoverage_232 C    
	Where    
	 C.mapJobId = @intJobID    
	       
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     



/*************************************************************************
 Move BAS data into the DataIOPolicyDivision table
*************************************************************************/

SET  @varLogMsg = 'Move BAS data into the DataIOPolicyDivision_232 table'

INSERT INTO DataIOPolicyDivision_232
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		--,[mapRecordType]
		--,[mapActionCode]
		--,[mapErrorCode]
		--,[ClientGroupID]
		--,[ClientKey]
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
		--,NULL									-- [mapRecordType]
		--,NULL									-- [mapActionCode]
		--,NULL									-- [mapErrorCode]
		--,NULL									-- [ClientGroupID]
		--,NULL									-- [ClientKey]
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
FROM edmPolicyDivision_232 P
	INNER JOIN DataIOIndividualAgreement_232 IA
		ON P.PolicyID = IA.PolicyID
		AND P.DivisionID = IA.DivisionID
		AND P.mapJobID = IA.mapJobID
WHERE P.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	

/*************************************************************************
 Move BAS data into the DataIOClaimantInfo table
*************************************************************************/ 


SET  @varLogMsg = 'Move BAS data into the DataIOClaimantInfo_232 table'

;with cte as
(

SELECT  distinct  								-- [ClientKey]
		Tmp.ClaimantCustomerID	as SubscriberID				-- [SubscriberID]
		,Tmp.ClaimantCustomerID	as MemberID				-- [MemberID]
			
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
FROM basClaimantInfo_232 C
	INNER JOIN #t Tmp
		ON C.ClaimID = Tmp.ClaimID
WHERE C.mapJobID = @intJobID
  --and DATEADD(dd, DATEDIFF(dd, 0, c.BeginRowDate), 0)   <= @BasRunDate
  --and c.EndRowDate >= @BasRunDate       
)
,
cte2 as (
	select SubscriberID					-- [SubscriberID]
		,MemberID					-- [MemberID]
		,ClaimID                          	-- [ClaimID]
		,max(ExtractDate) as ExtractDate
	from cte
	group by SubscriberID					-- [SubscriberID]
		,MemberID					-- [MemberID]
			
		,ClaimID                          	-- [ClaimID]
)


INSERT INTO	DataIOClaimantInfo_232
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
		,c.SubscriberID							-- [SubscriberID]
		,c.MemberID								-- [MemberID]
			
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
FROM cte c
	inner join cte2
		on c.claimid = cte2.claimid
			and c.extractdate = cte2.extractdate

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	




END TRY            
            
BEGIN CATCH              
     
      --Get the SP Name
   SELECT @varSPName = object_name(@@PROCID)
              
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
