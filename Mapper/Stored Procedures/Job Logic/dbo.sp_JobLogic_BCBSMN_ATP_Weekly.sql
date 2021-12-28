Create Procedure [STAGE].[sp_JobLogic_BCBSMN_ATP_Weekly] (  
	@intClientID  as int,  
	@intJobID  as int,  
	@intSystemID  as int,  
	@intJobRunLogID  as int,  
	@intTestMode  as int,  
	@intAuditMode  as int,  
	@intTrackChanges as int)  
  
As Begin
  
	/******************************************************************  
	Purpose :  This Proc will run job-specific logic for the Charter FUTA SUTA feed
	  
	Returns : None  
	  
	Authors :	Larry Huse 2/15/2021 - TASK0509674
	     
          
    History:    

	Notes :  
	  
	*******************************************************************/   
	  
	Declare @intError  int
	Declare @varMessage  varchar(255)
	Declare @varSPName  varchar(50)
	Declare @varLogMsg  varchar(500)
	Declare @vcRegValue  VARCHAR(255)
	  
	Declare @runDate DateTime
	Declare @dtePayrollBeginDate DateTime
	Declare @dtePayrollEndDate DateTime
	Declare @intArchiveLoadLogID int    
	declare @PayGroup varchar(255)   

	Begin Try

		Set @varSPName = object_name(@@procid) 

		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue      @intClientID,
									  @intJobID,
									 'JobRunDate',
									  @vcRegValue Output

		IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
		BEGIN
		 SET @runDate = convert(datetime,Convert (VarChar(8),GetDate(),112))
		END
		ELSE
		BEGIN
		 SET @runDate = convert(datetime,Convert (VarChar(8),Cast (@vcRegValue As DateTime),112))    
		END

		Select @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @runDate, 120)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


		/******************************************************************                        
		  Set Paygroup                        
		*******************************************************************/                         
		Set @varLogMsg = 'Set Paygroup'                         
                        
		Exec sp_mapGetDBRegValue @intClientID,                         
			  @intJobID,                         
			  'PayGroup',                        
			  @vcRegValue OUTPUT                        

		select @PayGroup = @vcRegValue
                               
		Set @vcRegValue = NULL                        
                         
		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(10),@PayGroup,101)
                        
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                           
                        
		/*************************************************************************                          
		 Get Last Load Loag Id                        
		*************************************************************************/                          
                          
		Exec sp_mapGetDBRegValue @intClientID,                           
		 @intJobID,                           
		 'RestoreArchiveFromLoadLogID',                          
		 @vcRegValue OUTPUT                          
                                 
		Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                          


		/******************************************************************
		  Get Prior Weekly Pay Period Dates
		*******************************************************************/
		Set @varLogMsg = 'Get Prior Weekly Pay Period Dates'

		select @dtePayrollEndDate = dateadd(dd,-3,@runDate)
		select @dtePayrollBeginDate = dateadd(dd,-6,@dtePayrollEndDate)

		Select @varLogMsg = @varLogMsg + ' - ' + Convert(VarChar, @dtePayrollBeginDate, 120) + ' - ' + Convert(VarChar, @dtePayrollEndDate, 120)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		declare @BasRunDate datetime = dateadd(dd,-1,@runDate)

		/*******************************************************************************************
		Add Header Rows
		*******************************************************************************************/
		Set @varLogMsg = 'Add Header Rows'

		INSERT INTO DataIOGenericBAS (
			mapDataChangeDate, 
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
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
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15)
		Select
			getdate(), 
			@intJobID, 
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'0H',
			'0H',
			'0H',
			'0H',
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null Union All
		Select
			getdate(), 
			@intJobID, 
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'0H',
			'0H1',
			'0H1',
			'0H1',
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null Union All
		Select
			getdate(), 
			@intJobID, 
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'1H',
			'1H',
			'1H',
			'1H',
			'Blue Cross Blue Shield MN',
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null Union All
		Select
			getdate(), 
			@intJobID, 
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'2H',
			'2H',
			'2H',
			'2H',
			'Pay Period ' + Convert (VarChar,@dtePayrollBeginDate,101) + ' - ' + Convert (VarChar,@dtePayrollEndDate,101),
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null,
			Null Union All

		Select
			getdate(), 
			@intJobID, 
			@intJobRunLogID,
			0,
			@intSystemID,
			@intClientID,
			'3H',
			'3H',
			'3H',
			'3H',
			'Name',
			'Payroll ID',
			'Claim#',
			'DOD',
			'LDW',
			'Payment Type',
			'Ben Effective Date',
			'PT RTW date',
			'FT RTW date',
			'Ben Period From',
			'Ben Period End',
			'Authorized End Date',
			'Contrib Ind.',
			'Contrib change date',
			'Process Date'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/*******************************************************************************************
		Add Detail Rows
		*******************************************************************************************/
		Set @varLogMsg = 'Add Detail Rows'

				
		INSERT INTO DataIOGenericBAS
		(
			 mapDataChangeDate
			,mapJobID
			,mapJobRunLogID
			,mapDirectionFlag
			,mapSystemID
			,mapClientID
			,mapRecordType
			,KeyField1
			,KeyField2
			,KeyField3
			,Field1
			,Field2
			,Field3
			,Field4
			,Field5
			,Field6
			,Field7
			,Field8
			,Field9
			,Field10
			,Field11
			,Field12
			,Field13
			,Field14
			,Field15
			,Field16
			,Field40
		)
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'D'
			,Cl.ClaimId
			,Cl.ClaimID
			,Replace (Convert (Char(10),CP.PaymentPeriodBeginDate, 101),'/','-') + '~' + Replace (Convert (Char(10),CP.PaymentPeriodEndDate, 101),'/','-')
			,RTrim (ME.NameLast) + ', ' + Me.NameFirst
			,ICI.EmployeeID
			,CL.ClaimID
			,Replace (Convert (Char(10),CLI.DisabilityBeginDate, 101),'/','-')
			,Replace (Convert (Char(10),CLI.LastWorkDate, 101),'/','-')
			,Case IP.EligibilityGroupLabelCode
				When '098' Then 'Caregiver'
				When '099' Then 'Parental'
				else 'STD'

			End
			,Replace (Convert (VarChar(10),IsNull (DateAdd (Day, 1,STD.UserEliminationPeriodEndDate),DateAdd (Day, 1, STD.PlanEliminationPeriodEndDate)), 101),'/','-')
			,Replace (Convert (Char(10),CLI.PartTimeRTWDate, 101),'/','-')
			,Replace (Convert (Char(10),CLI.FullTimeRTWDate, 101),'/','-')
			,Replace (Convert (Char(10),CP.PaymentPeriodBeginDate, 101),'/','-')
			,Replace (Convert (Char(10),CP.PaymentPeriodEndDate, 101),'/','-')
			,Replace (Convert (Char(10),CLI.DisabilityCertifyEndDate, 101),'/','-')
			,case
				when IP.EligibilityGroupLabelCode not in ('002','004')
					then ''
				else
					case
						when 
							dateadd(day, case
									when IP.EligibilityGroupLabelCode = '002'
										then 42
									else 
										91
								end,
							IsNull (DateAdd (Day, 1,STD.UserEliminationPeriodEndDate), 
								DateAdd (Day, 1, STD.PlanEliminationPeriodEndDate)))
									>= @dtePayrollBeginDate 
										Then 'Y' 
						Else '' 
					End
				end
			,case
				when IP.EligibilityGroupLabelCode not in ('002','004')
					then null
				else
							Replace (Convert (VarChar(10),
								dateadd(day, case
												when IP.EligibilityGroupLabelCode = '002'
													then 42
												else 
													91
											end,
									IsNull (DateAdd (Day, 1,STD.UserEliminationPeriodEndDate), 
										DateAdd (Day, 1, STD.PlanEliminationPeriodEndDate)))
								, 101),'/','-')
			end
			,Replace (Convert (Char(10),@dtePayrollEndDate, 101),'/','-')
			,IsNull (CS.mapActionCode,M.OCICurrentStatus)
			,convert(varchar(20),CS.ClaimStatusEffectiveDate,112)
		From DataIOClaim Cl
		inner Join DataIOClaimPayment CP
			On CP.mapJobId = Cl.mapJobId
			And CP.ClaimId = Cl.ClaimID
			 And CP.ExtractDate >= @dtePayrollBeginDate
			 AND CP.ExtractDate <= @BasRunDate
		Inner Join DataIOMember Me
			On	Me.mapJobID = Cl.mapJobID
			And Me.SubscriberID = Cl.SubscriberID
		Inner Join DataIOInsuredClaimInfo ICI
			On	ICI.mapJobID = CL.mapJobID
			And	ICI.ClaimID = Cl.ClaimID
		Inner Join DataIOClaimantInfo CLI
			On	CLI.SubscriberID = CL.SubscriberID
			And CLI.ClaimID = CL.ClaimID
			And CLI.mapJobID = CL.mapJobID
	  Inner Join DataIOIndividualAgreement IA                      
	   On Cl.SubscriberID = IA.SubscriberID                      
	   And Cl.ClaimID = IA.ClaimID                      
	   And Cl.mapJobID = IA.mapJobID    
	   and IA.PayGroupID = @PayGroup  
		Inner Join basIndividualPlan IP
			On	IP.mapJobId = Cl.mapJobId
			And	IP.ClaimId = Cl.ClaimId
		Inner Join DataIOSTDClaimCoverage STD
			On	STD.mapJobId = CL.mapJobId
			And STD.ClaimId = CL.ClaimId
		Inner Join DataIOClaimStatus CS   
		 On Cl.SubscriberID = CS.SubscriberID   
		 And Cl.ClaimID = CS.ClaimID   
		 And Cl.mapJobID = CS.mapJobID   
		Inner Join carOCIBASClaimStatusMapping M   
		 On M.BASEventCode = CS.ClaimStatusEventCode   
		 And M.BASTypeCode = CS.ClaimStatusTypeCode   
		 And M.BASReasonCode = CS.ClaimStatusReasonCode  
		Where CL.mapJobId = @intJobID
			And CLI.DisabilityCertifyEndDate Is Not Null
			And CLI.DisabilityBeginDate Is Not Null
			and CS.ClaimStatusTypeCode != 'MUERR'
		order by RTrim (ME.NameLast) + ', ' + Me.NameFirst

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


	End Try
	Begin Catch

		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)  

		-- Store the Error Message in the var  
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  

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
