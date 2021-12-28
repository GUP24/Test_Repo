SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS  ON
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveDependentCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveDependentCoverage]
GO
CREATE PROCEDURE [dbo].[stp_SaveDependentCoverage]
(
	@strDepCovNames		VARCHAR(600),
	@strDepCovVals		VARCHAR(2000),
	@intAppPerRecordID	INT,
	@datEffectiveDate	SMALLDATETIME,
	@intPerCovID		INT,
	@intEffEventID		INT  = NULL,
	@dtEffEventDate		SMALLDATETIME = NULL,
	@intCode		SMALLINT OUTPUT
	
)
/******************************************************************************************
PROCEDURE NAME:	stp_SaveDependentCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/15/2002
DESCRIPTION:	Save/Updates AppDependentCoverage Table
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
5/5/2005	yogesh			added code for the new ID generation, project 66-16
7/25/2005	SUBHASH		DepCov EventID & EventDate are as of PC save ID & Date values
2/10/2006	Subhash		Dependent coverage Term date need to be a day prior to the new benefit eff date(#5574) when using CBM
3/29/2006	yogesh		TD 5625 fix for cobra dependent coverage
2/28/2008	Subhash		TD 7489 COBRA coverage not required for Dep when begin and end dates are same
********************************************************************************************/

AS
SET NOCOUNT ON

--Variables for Table AppDependentCoverage
DECLARE	@AppDepRecordID_ADC		INT,
	@DependentCoveragesID_ADC	INT,
	@DependentsID_ADC		INT,
	@PersonsCoverageID_ADC		INT,
	@ProductStartDate_ADC		SMALLDATETIME,
	@CoverageBeginDate_ADC		SMALLDATETIME,
	@CoverageChangeDate_ADC		SMALLDATETIME,
	@CoverageEndDate_ADC		SMALLDATETIME,
	@PseudoSSN_ADC			VARCHAR(15),
	@eeElectionTypeID_ADC		INT,
	@eeEventID_ADC			INT,
	@EventDate_ADC			SMALLDATETIME,
	@PCPName1_ADC			VARCHAR(100),
	@PCPName2_ADC			VARCHAR(100),
	@OverageCoverageFlag_ADC	SMALLINT,
	@EmployerKey_ADC		VARCHAR(30),
	@eeApprovalFlagID_ADC		INT,
	@ApprovedBy_ADC			VARCHAR(50),
	@ApprovalDate_ADC		SMALLDATETIME,
	@RejectionReason_ADC		VARCHAR(155),
	@ProofDocument_ADC		VARCHAR(100),
	@ProofSubmissionDate_ADC	SMALLDATETIME,
	@SaveOrder_ADC			INT,
	@AppPersonRecordID_ADC		INT,
	@DataChangeDate_ADC		SMALLDATETIME,
	@AuditLogonID_ADC 		INT,
	@EstPCP1_ADC			tinyint,
	@EstPCP2_ADC			TINYINT,
	@PriorCoverageMonth_ADC		INT
--Local variables
DECLARE	@datCovBeginDate		SMALLDATETIME,
	@datCovChangeDate		SMALLDATETIME,
	@datCovEndDate			SMALLDATETIME,
	@intDepCovId			INT,
	@datCovBeginDate_ADC		SMALLDATETIME,
	@intTermRuleID			INT,
	@datEffDate			SMALLDATETIME,
	@intAppDepRecId			INT,
	@csrPerBenefit			CURSOR,
	@intAppPerRecID			INT,
	@bNewCoverage			INT,
	@AppDeprecordID_Temp 		INT,
	@DependentCoverageID_temp 	INT,
	@ProductStartDate_temp 		SMALLDATETIME,
	@PCP1Name_temp 			VARCHAR(50),
	@PCP2name_Temp 			VARCHAR(50),
	@EstPCP1_Temp			TINYINT,
	@EstPCP2_Temp			TINYINT,
	@PriorCoverageMonth_temp	INT,
	@AssignmentDate_temp 		SMALLDATETIME,
	@AssignmentDate 		SMALLDATETIME
	--@eeCoverageLevels 		INT			--Added - Tamara

DECLARE	@DependentsID			VARCHAR(10),
	@PersonsID			VARCHAR(10),	
	@eeEventID			VARCHAR(10),
	@EventDate			VARCHAR(30),
	@EmployersID			VARCHAR(10),
	@ProductsID			VARCHAR(10),
	@PCPName1			VARCHAR(100),
	@PCPName2			VARCHAR(100),
	@SameOptionFlag			VARCHAR(1),
	@SameCovFlag			VARCHAR(1),
	@ApprovalFlag			VARCHAR(10),
	@AuditLogonID			VARCHAR(10),
	@IsCovered			VARCHAR(10),
	@OldCoverageLevelsID		VARCHAR(10),
	@OldOptionsID			VARCHAR(10),
	@EstPCP1			VARCHAR(10),
	@EstPCP2			VARCHAR(10)


Declare	@CarrierStartDate_ADC smalldatetime,@OptionsID_ADC int, @eeCoverageLevelsID int, 
	@datCarrierStartDate smalldatetime,@NewOptionsID int,@NewCoverageLevelsID int,
	@OldCarriersID int, @NewCarriersID int,@DepCoverageEndDate smalldatetime
		
		

SELECT  @DependentsId = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @EmployersID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @ProductsID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @OldCoverageLevelsID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @OldOptionsID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @SameOptionFlag = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @SameCovFlag = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @PCPName1 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @PCPName2 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @eeEventID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @EventDate = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @IsCovered = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @ApprovalFlag = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @AuditLogonId = cast(SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3) as INT)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @PersonsId = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @EstPCP1 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @EstPCP2 = SUBSTRING(@strDepCovVals, 2, LEN(@strDepCovVals)-2)


Set @intAppPerRecID = @intAppPerRecordID
Set @datEffDate = @datEffectiveDate
--Set @AssignmentDate = getdate()
Set @intCode = 0
IF @intPerCovID <> -1 OR @intPerCovID IS NOT NULL
	BEGIN

		Set @intCode = 1

		--Initialize AppDependentCoverage Table variables
		SELECT	@AppDepRecordID_ADC = -1,
					@DependentCoveragesID_ADC = -1,
					@DependentsID_ADC = -1,
					@PersonsCoverageID_ADC = -1,
					@ProductStartDate_ADC = NULL,
					@CoverageBeginDate_ADC = NULL,
					@CoverageChangeDate_ADC = NULL,
					@CoverageEndDate_ADC = NULL,
					@PseudoSSN_ADC = "",
					@eeElectionTypeID_ADC = -1,
					@eeEventID_ADC = -1,
					@EventDate_ADC = NULL,
					@PCPName1_ADC = " ",
					@PCPName2_ADC = " ",
					@OverageCoverageFlag_ADC = 0,
					@EmployerKey_ADC = " ",
					@eeApprovalFlagID_ADC = -1,
					@ApprovedBy_ADC = " ",
					@ApprovalDate_ADC = NULL,
					@RejectionReason_ADC = " ",
					@ProofDocument_ADC = " ",
					@ProofSubmissionDate_ADC = NULL,
					@SaveOrder_ADC = -1,
					@AppPersonRecordID_ADC = -1,
					@DataChangeDate_ADC = GetDate(),
					@AuditLogonID_ADC = -1, 	
					@PriorCoverageMonth_ADC = 0 

		/** Get the New Option and Coverage level from the parent PersonCoverage or AppPersonCoverage record **/
		If Exists (Select * from AppPersonCoverage Where AppPersonRecordID = @intAppPerRecID and 
					(CoverageEndDate is NULL OR CoverageEndDate > convert(varchar(10),getdate(),101)))
			Select 	@NewOptionsID = OptionsID,
					@NewCoverageLevelsID = eeCoverageLevelsID
			From AppPersonCoverage Where AppPersonRecordID = @intAppPerRecID
		Else
			Select 	@NewOptionsID = OptionsID,
					@NewCoverageLevelsID = eeCoverageLevelsID
			From PersonCoverage Where PersonsCoverageID = @intPerCovID and CoverageEndDate is NULL
		

		SELECT TOP 1 	@AppDeprecordID_Temp = AppdepRecordID, 
						@datCovBeginDate = CoverageBeginDate, 
						@datCovChangeDate = CoverageChangeDate,
						@datCovEndDate = CoverageEndDate , 
						@DependentCoverageID_temp = DependentCoveragesID, 
						@ProductStartDate_temp = ProductStartDate, 
						@PCP1Name_temp = PCPName1, 
						@PCP2Name_temp = PCPName2 ,
						@EstPCP1_temp = EstPCP1Patient,
						@EstPCP2_temp = EstPCP2Patient,
						@PriorCoverageMonth_temp = PriorCoverageMonth,
						@AssignmentDate_temp = AssignmentDate,
						@datCarrierStartDate = CarrierStartDate
		FROM AppDependentCoverage 
		WHERE	DependentsID = @DependentsID AND 
				PersonsCoverageID = @intPerCovID AND 
				Datediff(day,CoverageChangeDate, @datEffDate) >= 0 
		Order by saveorder desc		

		IF @AppDeprecordID_Temp IS NULL OR @AppDeprecordID_Temp < 1
			BEGIN
				SELECT	@datCovBeginDate = CoverageBeginDate, 
							@datCovChangeDate = CoverageChangeDate, 
							@datCovEndDate = CoverageEndDate, 
							@DependentCoverageID_temp = DependentCoveragesID, 
							@ProductStartDate_temp = ProductStartDate, 
							@PCP1Name_temp = PCPName1, 
							@PCP2Name_temp = PCPName2, 
							@EstPCP1_temp = EstPCP1Patient,
							@EstPCP2_temp = EstPCP2Patient,
							@PriorCoverageMonth_temp = PriorCoverageMonth,
							@AssignmentDate_temp = AssignmentDate,
							@datCarrierStartDate = CarrierStartDate
				FROM DependentCoverage 
				WHERE DependentsID = @DependentsID AND 
						PersonsCoverageID = @intPerCovID AND 
						Datediff(day,CoverageChangeDate, @datEffDate) >= 0

				IF @DependentCoverageID_temp IS NOT NULL OR @DependentCoverageID_temp > 0 
					BEGIN
						SET @bNewCoverage = 1 -- Not New Dependent Coverage 
						SET @AppDeprecordID_Temp = 0
					END
				ELSE
					BEGIN
						SET @bNewCoverage = 0 -- New Dependent Coverage
						SET @AppDeprecordID_Temp = 0
					END
			END
		ELSE
			BEGIN
				SET @bNewCoverage = 1 -- Not New Dependent Coverage 
				SET @AppDeprecordID_Temp = 0
			END
		
		IF @bNewCoverage = 1
			BEGIN
				SET @CoverageBeginDate_ADC = @datCovBeginDate
				SET @CoverageChangeDate_ADC = @datCovChangeDate
				SET @CoverageEndDate_ADC = @datCovEndDate
				SET @ProductStartDate_ADC = @ProductStartDate_temp
				Set @PriorCoverageMonth_ADC = @PriorCoverageMonth_temp
				Set @CarrierStartDate_ADC = @datCarrierStartDate
			END
		ELSE
			BEGIN
				SET @CoverageBeginDate_ADC = @datEffDate
				SET @CoverageChangeDate_ADC = @datEffDate
				SET @CoverageEndDate_ADC = Null
				SET @ProductStartDate_ADC = @datEffDate
				SET @PriorCoverageMonth_ADC = 0
			END

		-- Assigning Values
		Set @PersonsCoverageID_ADC = @intPerCovID
		Set @DependentsID_ADC = @DependentsID
		If @eeEventID <> @intEffEventID And @intEffEventID is NOT NULL
			Set @eeEventID_ADC = @intEffEventID
		Else
			Set @eeEventID_ADC = @eeEventID

		If @EventDate <> @dtEffEventDate AND @dtEffEventDate is NOT NULL
			Set @EventDate_ADC = @dtEffEventDate
		Else
			Set @EventDate_ADC = @EventDate
		Set @AuditLogonID_ADC = @AuditLogonID

		-- Finding DependentCoverageID
		Exec stp_S_NewID 7,1,0,0,0,@DependentsID,@intPerCovID,@AuditLogonID,@intDepCovId output
		--EXEC stp_GetDependentCoverageID @DependentsID, @intPerCovID, @intDepCovId OUTPUT
		--Select 'New DependentCoveragesID = ', @intDepCovId
		Set @DependentCoveragesID_ADC = @intDepCovId	

		IF @ApprovalFlag = "Approved"
			BEGIN
				Set @ApprovalDate_ADC = GetDate()
				Set @ApprovedBy_ADC = @AuditLogonID
				Set @eeApprovalFlagID_ADC = 1
			END
		ELSE
			BEGIN	
				Set @eeApprovalFlagID_ADC = 2
				Set @ApprovalDate_ADC = NULL
				Set @ApprovedBy_ADC = Null
			END

		Set @eeElectionTypeID_ADC = 1 -- Selected by Campus	


	IF @SameOptionFlag = 0 AND @bNewCoverage =1 
	BEGIN		
		Set @PCPName1_ADC = @PCP1Name_Temp         			 									
		Set @PCPName2_ADC = @PCP2Name_Temp
		Set @EstPCP1_ADC = @EstPCP1_temp	
		Set @EstPCP2_ADC = @EstPCP2_temp	
	End
	ELSE
	BEGIN	
		Set @PCPName1_ADC = @PCPName1
		Set @PCPName2_ADC = @PCPName2
		Set @EstPCP1_ADC = @EstPCP1
		Set @EstPCP2_ADC = @EstPCP2
	END

	Set @AppPersonRecordID_ADC = @intAppPerRecID    			

	SELECT @SaveOrder_ADC = ISNULL(MAX(SaveOrder)+1, 1) 
	FROM AppDependentCoverage 
	WHERE AppPersonRecordID = @AppPersonRecordID_ADC

	SELECT @AppDepRecordID_ADC =  AppDepRecordID			
	FROM AppDependentCoverage 
	WHERE DependentsID = @DependentsID_ADC AND 
			PersonsCoverageID = @PersonsCoverageID_ADC AND 
			appPersonRecordID = @AppPersonRecordID_ADC

	IF @IsCovered = 'FALSE'
		BEGIN
	--select '1'
			IF @DependentCoveragesID_ADC IS NOT NULL OR @DependentCoveragesID_ADC <> -1
				BEGIN	
					SELECT @AssignmentDate = @AssignmentDate_temp
					IF @bNewCoverage = 0
						BEGIN				
							SELECT @intCode = 0
							RETURN
						END
					Else
						Begin
							SELECT @intTermRuleID = (SELECT DISTINCT TerminateWaitingRuleID 
											FROM EmployersWaitingRule 
											WHERE EmployersID= @EmployersID 
											AND productID = @ProductsID
											AND eeEventID = @eeEventID)
							If @intTermRuleID > 0 
								BEGIN
								EXEC stp_CalculateBeginandChangeDate @intTermRuleID, @EventDate, @datEffDate OUTPUT
								END
							ELSE
								BEGIN
								SELECT @datEffDate = @EventDate
								END
							if @eeEventID = 29
								Set @datEffDate = DateAdd(day,-1,@datEffectiveDate)
							IF @CoverageEndDate_ADC IS NULL
								BEGIN
								SELECT @CoverageEndDate_ADC = @datEffDate
								IF @CoverageChangeDate_ADC > @CoverageEndDate_ADC					
									SELECT @CoverageEndDate_ADC = @CoverageChangeDate_ADC
								END
							
							-- TD 5625 FIX BEGIN
							-- If the Dependent Coverage record is already termed and the 
							-- termination date on that record matches with the one that is
							-- currently being inserted/updated then do not process the record.
							Select @DepCoverageEndDate = CoverageEndDate from DependentCoverage Where DependentCoveragesID = @DependentCoveragesID_ADC
							
							If convert(smalldatetime,@DepCoverageEndDate,101) = convert(smalldatetime,@CoverageEndDate_ADC,101)
								Begin
									SELECT @intCode = 0
									RETURN
								End
							-- TD 5625 FIX END
							
							IF @AppDepRecordID_ADC = -1 Or @AppDepRecordID_ADC IS NULL
								BEGIN
									--SELECT @AppDepRecordID_ADC = (SELECT ISNULL(MAX(AppDepRecordId)+1, 1) MaxVal FROM AppDependentCoverage)						
									
									Exec stp_S_NewID 8,1,0,0,0,0,0,@AuditLogonID,@AppDepRecordID_ADC output
									
									INSERT INTO AppDependentCoverage 
									(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
									CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
									EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
									RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
									AppPersonRecordID, DataChangeDate, AuditLogonID,CarrierTerminationDate,ProdOptCovTerminationDate,ProductsID,
									OptionsID,eeCoverageLevelsID,CarrierStartDate)

									VALUES
									(
										@AppDepRecordID_ADC,
										@DependentCoveragesID_ADC,
										@DependentsID_ADC,
										@PersonsCoverageID_ADC,
										@EmployersID,
										CONVERT(SMALLDATETIME, @ProductStartDate_ADC),
										CONVERT(SMALLDATETIME, @CoverageBeginDate_ADC),
										CONVERT(SMALLDATETIME, @CoverageChangeDate_ADC),
										CONVERT(SMALLDATETIME, @CoverageEndDate_ADC),
										Null,	
										@PseudoSSN_ADC,
										@eeElectionTypeID_ADC,
										@eeEventID_ADC,
										CONVERT(SMALLDATETIME, @EventDate_ADC),
										@PCPName1_ADC,
										@PCPName2_ADC,
										@EstPCP1_ADC,
										@EstPCP2_ADC,
										@AssignmentDate,
										@OverageCoverageFlag_ADC,
										@EmployerKey_ADC,
										@eeApprovalFlagID_ADC,
										@ApprovedBy_ADC,
										CONVERT(SMALLDATETIME, @ApprovalDate_ADC),
										@RejectionReason_ADC,
										@ProofDocument_ADC,
										@ProofSubmissionDate_ADC,
										@SaveOrder_ADC,
										@PriorCoverageMonth_ADC,
										Null,
										Null,
										@AppPersonRecordID_ADC,
										CONVERT(SMALLDATETIME, @DataChangeDate_ADC),
										@AuditLogonID_ADC,
										convert(varchar(10),@CoverageEndDate_ADC,101),
										convert(varchar(10),@CoverageEndDate_ADC,101),
										@ProductsID,
										@OldOptionsID,
										@OldCoverageLevelsID,
										@CarrierStartDate_ADC
									)

									SELECT @intCode = @@ERROR

									UPDATE	Dependents
									SET		VerificationFlag = 0,
											VerificationChangeDate = getdate(),
											AuditLogonID = @AuditLogonID_ADC
									WHERE	DependentsID = @DependentsID_ADC
											AND VerificationFlag = 2

								END
							ELSE
								BEGIN
									UPDATE AppDependentCoverage
									SET	DependentCoveragesID = @DependentCoveragesID_ADC,
											DependentsID = @DependentsID_ADC,
											PersonsCoverageID = @PersonsCoverageID_ADC,
											ProductStartDate = CONVERT(SMALLDATETIME, @ProductStartDate_ADC),
											CoverageBeginDate = CONVERT(SMALLDATETIME, @CoverageBeginDate_ADC),
											CoverageChangeDate = CONVERT(SMALLDATETIME, @CoverageChangeDate_ADC),
											CoverageEndDate = CONVERT(SMALLDATETIME, @CoverageEndDate_ADC),
											TerminationAssignmentDate = Null,
											PseudoSSN = @PseudoSSN_ADC,
											eeElectionTypeID = @eeElectionTypeID_ADC,
											eeEventID = @eeEventID_ADC,
											EventDate = CONVERT(SMALLDATETIME, @EventDate_ADC),
											PCPName1 = @PCPName1_ADC,
											PCPName2 = @PCPName2_ADC,
											EstPCP1Patient = @EstPCP1_ADC,
											EstPCP2Patient = @EstPCP2_ADC,
											AssignmentDate = @Assignmentdate,
											OverageCoverageFlag = @OverageCoverageFlag_ADC,
											EmployerKey = @EmployerKey_ADC,
											eeApprovalFlagID = @eeApprovalFlagID_ADC,
											ApprovedBy = @ApprovedBy_ADC,
											ApprovalDate = CONVERT(SMALLDATETIME, @ApprovalDate_ADC),
											RejectionReason = @RejectionReason_ADC,
											ProofDocument = @ProofDocument_ADC,
											ProofSubmissionDate = @ProofSubmissionDate_ADC,
											SaveOrder = @SaveOrder_ADC,
											PriorCoverageMonth = @PriorCoverageMonth_ADC,
											AppPersonRecordID = @AppPersonRecordID_ADC,
											DataChangeDate = CONVERT(SMALLDATETIME, @DataChangeDate_ADC),
											AuditLogonID = @AuditLogonID_ADC,
											CarrierTerminationDate = convert(varchar(10),@CoverageEndDate_ADC,101),
											ProdOptCovTerminationDate = convert(varchar(10),@CoverageEndDate_ADC,101),
											ProductsID = @ProductsID,
											OptionsID = @OldOptionsID,
											eeCoverageLevelsID = @OldCoverageLevelsID,
											CarrierStartDate = @CarrierStartDate_ADC
									WHERE AppDepRecordId = @AppDepRecordID_ADC

									SELECT @intCode = @@ERROR
								END

							/** COBRA Processing **/	
							If (@CoverageEndDate_ADC is NOT NULL And datediff(day, @CoverageBeginDate_ADC, @CoverageEndDate_ADC) > 0)
								EXEC STP_ProcessCOBRAForPersonAndDependent 	@PersonsID, @eeEventID_ADC, @EventDate_ADC, 
																					@AuditLogonID_ADC, 1,@DependentsID, 
																					@OldOptionsID, @OldCoverageLevelsID, @ProductsID,0
						END
				END
		END
	ELSE
		BEGIN
			--select '2'
				--Set @eeEventID_ADC = @eeEventID
				Set @datEffDate = @datEffectiveDate
				--Insert into Test1 Values (@datEffectiveDate, @datCovBeginDate, @CoverageEndDate_ADC, @SameOptionFlag, @DependentsID_ADC	)
				Set @AssignmentDate = @AssignmentDate_temp
				
				IF (@bNewCoverage = 0) OR (@CoverageEndDate_ADC IS NOT NULL) OR (@SameOptionFlag = 1)
					BEGIN
						Set @CoverageBeginDate_ADC = @datEffDate
						Set @CoverageChangeDate_ADC = @datEffDate
						Set @AssignmentDate = getdate()
					END
				ELSE
					BEGIN			
						IF @SameCovFlag = 1
							BEGIN
								Set @CoverageChangeDate_ADC = @datEffDate
								Set @AssignmentDate = getdate()
							END
	
						SELECT @CoverageEndDate_ADC = Null

						IF @CoverageBeginDate_ADC IS NULL
							BEGIN
								Set 	@CoverageBeginDate_ADC = @datEffDate
								Set	@CoverageChangeDate_ADC = @datEffDate
								Set	@AssignmentDate = getdate()
							END
					END
		
				Set @CoverageEndDate_ADC = Null
		
		
				/** Code for New fields that were added to DependentCoverage tables for Release 6.6 -- Yogesh **/
				Select @OldCarriersID = CarriersID from Options Where OptionsID = @OldOptionsID
				Select @NewCarriersID = CarriersID from Options Where OptionsID = @NewOptionsID
		
				If @OldCarriersID <> @NewCarriersID
					Set @CarrierStartDate_ADC = @datEffDate
				Else
					Begin
						If @datCarrierStartDate is NULL
							Set @CarrierStartDate_ADC = @datEffDate
						Else
							Set @CarrierStartDate_ADC = @datCarrierStartDate
					End
				/** End New Code **/
		
				IF @AppDepRecordID_ADC = -1 Or @AppDepRecordID_ADC IS NULL
					BEGIN
						--SELECT @AppDepRecordID_ADC = (SELECT ISNULL(MAX(AppDepRecordId)+1, 1) MaxVal FROM AppDependentCoverage)
						--select '6'
						Exec stp_S_NewID 8,1,0,0,0,0,0,@AuditLogonID,@AppDepRecordID_ADC output
						--Select 'New Dep Rec ID', @AppDepRecordID_ADC
						INSERT INTO AppDependentCoverage 
							(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
							CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
							EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
							RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
							AppPersonRecordID, DataChangeDate, AuditLogonID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,
							ProductsID,OptionsID,eeCoverageLevelsID)
			
						VALUES
						(
							@AppDepRecordID_ADC,
							@DependentCoveragesID_ADC,
							@DependentsID_ADC,
							@PersonsCoverageID_ADC,
							@EmployersID,
							CONVERT(SMALLDATETIME, @ProductStartDate_ADC),
							CONVERT(SMALLDATETIME, @CoverageBeginDate_ADC),
							CONVERT(SMALLDATETIME, @CoverageChangeDate_ADC),
							CONVERT(SMALLDATETIME, @CoverageEndDate_ADC),
							Null,
							@PseudoSSN_ADC,
							@eeElectionTypeID_ADC,
							@eeEventID_ADC,
							CONVERT(SMALLDATETIME, @EventDate_ADC),
							@PCPName1_ADC,
							@PCPName2_ADC,
							@EstPCP1_ADC,
							@EstPCP2_ADC,
							@Assignmentdate,
							@OverageCoverageFlag_ADC,
							@EmployerKey_ADC,
							@eeApprovalFlagID_ADC,
							@ApprovedBy_ADC,
							CONVERT(SMALLDATETIME, @ApprovalDate_ADC),
							@RejectionReason_ADC,
							@ProofDocument_ADC,
							@ProofSubmissionDate_ADC,
							@SaveOrder_ADC,
							@PriorCoverageMonth_ADC,
							Null,
							Null,
							@AppPersonRecordID_ADC,
							CONVERT(SMALLDATETIME,@DataChangeDate_ADC),
							@AuditLogonID_ADC,
							convert(varchar(10),@CarrierStartDate_ADC,101),
							Null,
							Null,
							@ProductsID,
							@NewOptionsID,
							@NewCoverageLevelsID
						)	

						SELECT @intCode = @@ERROR

						UPDATE	Dependents
						SET		VerificationFlag = 0,
								VerificationChangeDate = getdate(),
								AuditLogonID = @AuditLogonID_ADC
						WHERE	DependentsID = @DependentsID_ADC
								AND VerificationFlag = 2

					END
				ELSE
					BEGIN
						UPDATE AppDependentCoverage
						SET	DependentCoveragesID = @DependentCoveragesID_ADC,
								DependentsID = @DependentsID_ADC,
								PersonsCoverageID = @PersonsCoverageID_ADC,
								ProductStartDate = CONVERT(SMALLDATETIME, @ProductStartDate_ADC),
								CoverageBeginDate = CONVERT(SMALLDATETIME, @CoverageBeginDate_ADC),
								CoverageChangeDate = CONVERT(SMALLDATETIME, @CoverageChangeDate_ADC),
								CoverageEndDate = CONVERT(SMALLDATETIME, @CoverageEndDate_ADC),
								TerminationAssignmentDate = Null,
								PseudoSSN = @PseudoSSN_ADC,
								eeElectionTypeID = @eeElectionTypeID_ADC,
								eeEventID = @eeEventID_ADC,
								EventDate = CONVERT(SMALLDATETIME,@EventDate_ADC),
								PCPName1 = @PCPName1_ADC,
								PCPName2 = @PCPName2_ADC,
								EstPCP1Patient = @EstPCP1_ADC,
								EstPCP2Patient = @EstPCP2_ADC,
								AssignmentDate = @Assignmentdate,
								OverageCoverageFlag = @OverageCoverageFlag_ADC,
								EmployerKey = @EmployerKey_ADC,
								eeApprovalFlagID = @eeApprovalFlagID_ADC,
								ApprovedBy = @ApprovedBy_ADC,
								ApprovalDate = CONVERT(SMALLDATETIME, @ApprovalDate_ADC),
								RejectionReason = @RejectionReason_ADC,
								ProofDocument = @ProofDocument_ADC,
								ProofSubmissionDate = @ProofSubmissionDate_ADC,
								SaveOrder = @SaveOrder_ADC,
								PriorCoverageMonth = @PriorCoverageMonth_ADC,
								AppPersonRecordID = @AppPersonRecordID_ADC,
								DataChangeDate = CONVERT(SMALLDATETIME, @DataChangeDate_ADC),
								AuditLogonID = @AuditLogonID_ADC,
								CarrierStartDate = convert(varchar(10),@CarrierStartDate_ADC,101),
								CarrierTerminationDate = Null,
								ProdOptCovTerminationDate = Null,
								ProductsID = @ProductsID,
								OptionsID = @NewOptionsID,
								eeCoverageLevelsID = @NewCoverageLevelsID
						WHERE AppDepRecordId = @AppDepRecordID_ADC
						SELECT @intCode = @@ERROR
					END
		
					/** If there is a current COBRA record that has not been sent and the person is getting coverage back then do not send the 
						Cobra record out -- Spec 66-01, yogesh , 4/21/2005
					**/
					if exists (Select *  from PersonDependentCobraCoverage Where 	DependentsID = @DependentsID_ADC and 
																				RecordStatusFlag = 0 and
																				SendStatusFlag = 0 and
																				ProductsID = @ProductsID) and @eeApprovalFlagID_ADC = 1
						EXEC STP_ProcessCOBRAForPersonAndDependent 	@PersonsID, @eeEventID_ADC, @EventDate_ADC, 
																	@AuditLogonID_ADC, 0,@DependentsID, 
																	0, 0, @ProductsID,1

		
		END
	END
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
