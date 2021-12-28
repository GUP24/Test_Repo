SET QUOTED_IDENTIFIER OFF
SET ANSI_NULLS  ON
GO
IF EXISTS (SELECT  * FROM sysobjects 
		WHERE ID = object_id(N'[dbo].[stp_SaveNYDependentCoverage]') 
			AND OBJECTPROPERTY(id, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_SaveNYDependentCoverage]
GO
CREATE PROCEDURE [dbo].[stp_SaveNYDependentCoverage]
(
	@strDepCovNames		VARCHAR(600),
	@strDepCovVals		VARCHAR(2000),
	@datEffectiveDate	SMALLDATETIME,
	@intPersonCovID		INT,
	@intCode		SMALLINT OUTPUT
)
/******************************************************************************************
PROCEDURE NAME:	stp_SaveNYDependentCoverage
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/19/2002
DESCRIPTION:	Save/Updates NextYearDependentcoverage
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
12/20/2004	yogesh		if CY dependent coverage is termed and ee elects coverage that
						covers the dependent in the NY then reset the CoverageBeginDate
						to the new effective date -- TD 2098
4/25/2005	yogesh		Changed this procedure to handle 66-01 project. New fields on the NextYearDependentCoverage table.							
5/5/2005	yogesh			added code for the new ID generation, project 66-16
********************************************************************************************/

AS
SET NOCOUNT ON

--NextYearDependentCoverage Table Variables
DECLARE	@DependentCoveragesID_NYDC	INT,
			@DependentsID_NYDC		INT,
			@PersonsCoverageID_NYDC		INT,
			@ProductStartDate_NYDC		SMALLDATETIME,
			@CoverageBeginDate_NYDC		SMALLDATETIME,
			@CoverageChangeDate_NYDC	SMALLDATETIME,
			@CoverageEndDate_NYDC		SMALLDATETIME,
			@PseudoSSN_NYDC			VARCHAR(15),
			@eeElectionTypeID_NYDC		INT,
			@eeEventID_NYDC			INT,
			@EventDate_NYDC			SMALLDATETIME,
			@PCPName1_NYDC			VARCHAR(100),
			@PCPName2_NYDC			VARCHAR(100),
			@OverageCoverageFlag_NYDC	TINYINT,
			@EmployerKey_NYDC		VARCHAR(30),
			@DataChangeDate_NYDC		SMALLDATETIME,
			@AuditLogonID_NYDC		INT,
			@EstPCP1_NYDC			TINYINT,
			@EstPCP2_NYDC			TINYINT,
			@PriorCoverageMonth_NYDC	INT

--Local Variables
DECLARE	@csrPerBenefit			CURSOR,
			@intAppPerRecID			INT,
			@intPerCovID			INT,
			@blnUseFlag			TINYINT,
			@intRowCount			INT,	
			@datNYPlanStartDate_Emp		SMALLDATETIME,
			@datCovChangeDate_NYDC		SMALLDATETIME,
			@datEffDate			SMALLDATETIME,
			@datCovBeginDate_DC		SMALLDATETIME,
			@datCovChangeDate_DC		SMALLDATETIME,
			@datCovBeginDate_ADC		SMALLDATETIME,
			@datCovChangeDate_ADC		SMALLDATETIME,
			@ProductStartDate_ADC		SMALLDATETIME,
			@ProductStartDate_DC		SMALLDATETIME,
			@PriorCoverageMonth_DC		INT,
			@PriorCoverageMonth_ADC		INT,
			@AssignmentDate_DC		SMALLDATETIME,
			@AssignmentDate_ADC		SMALLDATETIME

DECLARE	@T_DependentsID			VARCHAR(10),
			@T_PersonsID			VARCHAR(10),	
			@T_eeEventID			VARCHAR(10),
			@T_EventDate			VARCHAR(30),
			@T_EmployersID			VARCHAR(10),
			@T_ProductsID			VARCHAR(10),
			@PCPName1			VARCHAR(100),
			@PCPName2			VARCHAR(100),
			@T_SameOptionFlag		VARCHAR(1),
			@T_SameCovFlag			VARCHAR(1),
			@T_AuditLogonID			VARCHAR(10),
			@IsCoveredForOE			VARCHAR(10),
			@T_EstPCP1			VARCHAR(10),
			@T_EstPCP2			VARCHAR(10)
	
DECLARE	@DependentsID			INT,
			@PersonsID			INT,	
			@eeEventID			INT,
			@EventDate			SMALLDATETIME,
			@EmployersID			INT,
			@ProductsID			INT,
			@SameOptionFlag			TINYINT,
			@SameCovFlag			TINYINT,
			@AuditLogonID			INT,
			@EstPCP1			TINYINT,
			@EstPCP2			TINYINT,
			@AssignmentDate_NYDC		SMALLDATETIME

Declare @datcyCoverageEndDate smalldatetime


Declare @datCYCarrierStartDate smalldatetime,@ProdOptCovTerminationDate_NYDC smalldatetime,@OptionsID_NYDC int,@eeCoverageLevelsID_NYDC int
Declare	@CYOptionsID int,@CYeeCoverageLevelsID int,@CarrierStartDate_NYDC smalldatetime,@CarrierTerminationDate_NYDC smalldatetime
Declare @OldCarriersID int, @NewCarriersID int
--Initiliaze Variables
SELECT 	@DependentCoveragesID_NYDC = -1,
			@DependentsID_NYDC = -1,
			@PersonsCoverageID_NYDC = -1,
			@ProductStartDate_NYDC = NULL,
			@CoverageBeginDate_NYDC = NULL,
			@CoverageChangeDate_NYDC = NULL,
			@CoverageEndDate_NYDC = NULL,
			@PseudoSSN_NYDC = "",
			@eeElectionTypeID_NYDC = -1,
			@eeEventID_NYDC = -1,
			@EventDate_NYDC	= NULL,
			@PCPName1_NYDC = "",
			@PCPName2_NYDC = "",
			@OverageCoverageFlag_NYDC = 0,
			@EmployerKey_NYDC = "",
			@DataChangeDate_NYDC = GetDate(),
			@AuditLogonID_NYDC = -1

SELECT  @T_DependentsId = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_EmployersID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_ProductsID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_SameOptionFlag = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_SameCovFlag = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @PCPName1 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @PCPName2 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_eeEventID = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_EventDate = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @IsCoveredForOE = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_AuditLogonId = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_PersonsId = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_EstPCP1 = SUBSTRING(@strDepCovVals, 2, CHARINDEX(",", @strDepCovVals) -3)
SELECT @strDepCovVals =  RIGHT(@strDepCovVals, LEN(@strDepCovVals) - CHARINDEX(",", @strDepCovVals))

SELECT  @T_ESTPCP2 = SUBSTRING(@strDepCovVals, 2, LEN(@strDepCovVals)-2)

--This insert is for test purpose only. 
/*delete from Tmp_CYDepCov
Insert INTO Tmp_CYDepCov values (1, @DependentsID, Getdate())
Insert INTO Tmp_CYDepCov values (2, @EmployersID, Getdate())
Insert INTO Tmp_CYDepCov values (3, @ProductsID, Getdate())
Insert INTO Tmp_CYDepCov values (4, @SameOptionFlag, Getdate())
Insert INTO Tmp_CYDepCov values (5, @SameCovFlag, Getdate())
Insert INTO Tmp_CYDepCov values (6, @PCPName1, Getdate())
Insert INTO Tmp_CYDepCov values (7, @PCPName2, Getdate())
Insert INTO Tmp_CYDepCov values (8, @eeEventID, Getdate())
Insert INTO Tmp_CYDepCov values (9, @EventDate, Getdate())
Insert INTO Tmp_CYDepCov values (10, @IsCoveredForOE, Getdate())
Insert INTO Tmp_CYDepCov values (11, @AuditLogonID, Getdate())
Insert INTO Tmp_CYDepCov values (12, @PersonsID, Getdate())
*/
--end 
Set @DependentsID = convert(Int, @T_DependentsID) 
Set @PersonsID = convert(Int, @T_PersonsID)
Set @eeEventID = convert(Int, @T_eeEventID)
Set @EventDate = convert(Smalldatetime, @T_EventDate)
Set @EmployersID = convert(Int, @T_EmployersID)
Set @ProductsID	= convert(Int, @T_ProductsID)
Set @SameOptionFlag = convert(TinyInt, @T_SameOptionFlag)
Set @SameCovFlag = convert(tinyInt, @T_SameCovFlag)
Set @AuditLogonID = convert(Int, @T_AuditLogonID)
Set @EstPCP1 = convert(tinyint, @T_EstPCP1)
Set @EstPCP2 = convert(tinyint, @T_EstPCP2)

EXEC Stp_GetCurrentYearPersonBenefit_NYSave @PersonsID, @ProductsID, @EmployersID, 
		@datEffectiveDate, @csrResults = @csrPerBenefit OUTPUT

FETCH NEXT FROM @csrPerBenefit INTO @intAppPerRecID, @intPerCovID
CLOSE @csrPerBenefit
DEALLOCATE @csrPerBenefit

IF @intPerCovID IS NULL
	Set @intPerCovID = 0

Set @intCode = 1

IF @intPersonCovID > 0
	BEGIN

		SELECT @datNYPlanStartDate_Emp = ProductPlanStartDate 
			FROM NextYearProducts 
		WHERE	EmployersID = @EmployersID AND
				ProductsID = @ProductsID

		SELECT @datCovChangeDate_NYDC = CoverageChangeDate 
			FROM  NextYearDependentCoverage 
		WHERE	DependentsID = @DependentsID AND 
				PersonsCoverageID = @intPersonCovID

		IF @intAppPerRecID < 1 AND @intPerCovID > 0
			BEGIN
	  			Set @blnUseFlag = 1 

				SELECT 	@datCovBeginDate_DC = CoverageBeginDate,
							@datCovChangeDate_DC = CoverageChangeDate,
							@ProductStartDate_DC = ProductStartDate,
							@PriorCoverageMonth_DC = PriorCoverageMonth,
							@AssignmentDate_DC = AssignmentDate,
							@datcyCoverageEndDate = CoverageEndDate,
							@CYOptionsID = OptionsID,
							@datCYCarrierStartDate = CarrierStartDate
				FROM DependentCoverage 
				WHERE	DependentsID = @DependentsID AND
						PersonsCoverageID = @intPerCovID	

				-- If there is no dependent coverage, dependent is new
				IF @datCovBeginDate_DC IS NULL 
					Set @blnUseFlag = 0
				Else
					Begin
						if @CYOptionsID is NULL 
							Select @CYOptionsID = OptionsID 
							FROM PersonCoverage Where 	PersonsID = @PersonsID	and
															ProductsID = @ProductsID	
					End
		
			END
  		ELSE IF	@intAppPerRecID > 0 AND @intPerCovID > 0
			BEGIN   
				Set @blnUseFlag = 2 
				Select	
					@datCovBeginDate_ADC = CoverageBeginDate,
					@datCovChangeDate_ADC = CoverageChangeDate,
					@ProductStartDate_ADC = ProductStartDate,
					@PriorCoverageMonth_ADC = PriorCoverageMonth,
					@AssignmentDate_ADC = AssignmentDate,
					@datcyCoverageEndDate = CoverageEndDate,
					@CYOptionsID = OptionsID,
					@datCYCarrierStartDate = CarrierStartDate
				FROM AppDependentCoverage 
				WHERE	DependentsID = @DependentsID AND 
						PersonsCoverageID = @intPerCovID AND
						appPersonRecordID = @intAppPerRecID
	
				-- If there is no dependent coverage, dependent is new
				IF @datCovBeginDate_ADC IS NULL 
					Set @blnUseFlag = 0
				Else
					Begin
						if @CYOptionsID is NULL 
							Select @CYOptionsID = OptionsID 
							FROM AppPersonCoverage Where 	PersonsID = @PersonsID	and
																ProductsID = @ProductsID	
					End


			END
		ELSE
    			Set @blnUseFlag = 0
	
		--	Set @AssignmentDate = getdate()
		
		Select 		@OptionsID_NYDC = OptionsID,
					@eeCoverageLevelsID_NYDC = eeCoverageLevelsID
		From NextYearPersonCoverage 
		Where 	PersonsID = @PersonsID AND
				ProductsID = @ProductsID

		SELECT	@DependentCoveragesID_NYDC = DependentCoveragesID,
					@DependentsID_NYDC = DependentsID,
					@ProductStartDate_NYDC = ProductStartDate,
					@PersonsCoverageID_NYDC = PersonsCoverageID,
					@CoverageBeginDate_NYDC = CoverageBeginDate,
					@CoverageChangeDate_NYDC = CoverageChangeDate,
					@CoverageEndDate_NYDC = CoverageEndDate,
					@PseudoSSN_NYDC = PseudoSSN,
					@eeElectionTypeID_NYDC = eeElectionTypeID,
					@eeEventID_NYDC = eeEventID,
					@EventDate_NYDC	= EventDate,
					@PCPName1_NYDC = PCPName1,
					@PCPName2_NYDC = PCPName2,
					@EstPCP1_NYDC = EstPCP1Patient,
					@EstPCP2_NYDC = EstPCP2Patient,
					@OverageCoverageFlag_NYDC = OverageCoverageFlag,
					@PriorCoverageMonth_NYDC = PriorCoverageMonth,
					@EmployerKey_NYDC = EmployerKey,
					@DataChangeDate_NYDC = DataChangeDate,
					@AuditLogonID_NYDC = AuditLogonID,
					@AssignmentDate_NYDC = AssignmentDate,
					@CarrierStartDate_NYDC = CarrierStartDate,
					@CarrierTerminationDate_NYDC = CarrierTerminationDate,
					@ProdOptCovTerminationDate_NYDC = ProdOptCovTerminationDate
		FROM NextYearDependentCoverage
		WHERE	DependentsID = @DependentsID AND
				PersonsCoverageID = @intPersonCovID

		SELECT @intRowCount = @@ROWCOUNT

		SET @PersonsCoverageID_NYDC = @intPersonCovID	

		IF @intRowCount > 0 
			BEGIN
				SET @eeEventID_NYDC = @eeEventID
				SET @EventDate_NYDC = @EventDate
				SET @eeElectionTypeID_NYDC = 1
				SET @AuditLogonID_NYDC = @AuditLogonID
		
				IF @IsCoveredForOE = 'False'
					BEGIN
						IF @datNYPlanStartDate_Emp > @datCovChangeDate_NYDC
		        				SET @CoverageEndDate_NYDC = @datNYPlanStartDate_Emp
	      	      				ELSE
      	        					SET @CoverageEndDate_NYDC = @datCovChangeDate_NYDC
      	
						SET @PCPName1_NYDC = ""
						SET @PCPName2_NYDC = ""				
						
						If (@CarrierTerminationDate_NYDC is NULL) and (@CarrierStartDate_NYDC is NOT NULL)
							Begin
								If @datNYPlanStartDate_Emp > @datCovChangeDate_NYDC
									Set @CarrierTerminationDate_NYDC = @datNYPlanStartDate_Emp
								Else
									Set	@CarrierTerminationDate_NYDC = @datCovChangeDate_NYDC
							End

						If (@ProdOptCovTerminationDate_NYDC is NULL)
							Begin
								If @datNYPlanStartDate_Emp > @datCovChangeDate_NYDC
									Set @ProdOptCovTerminationDate_NYDC = @datNYPlanStartDate_Emp
								Else
									Set @ProdOptCovTerminationDate_NYDC = @datCovChangeDate_NYDC
							End
					END
				ELSE
					BEGIN

						IF DATEDIFF(DAY, @datNYPlanStartDate_Emp, @datEffectiveDate) > 0
       						SET @datEffDate = @datEffectiveDate
   						ELSE
       						SET @datEffDate = @datNYPlanStartDate_Emp
			
						IF @SameOptionFlag = 0 
							BEGIN
								IF @blnUseFlag = 0 
									BEGIN
										SET @CoverageBeginDate_NYDC = @datEffDate
                    								SET @CoverageChangeDate_NYDC = @datEffDate
										-- In case the dependent has a CY coverage the productStartDate was being incorrectly set to planstartdate
										SELECT @ProductStartDate_NYDC = 	Case	When (@ProductStartDate_DC is NULL) Then 
																				Case 	When (@ProductStartDate_ADC is null) then @datEffDate 
																						Else @ProductStartDate_ADC 
																						End
																					Else @ProductStartDate_DC 
																					End
										SET @PriorCoverageMonth_NYDC = 0
										SET @AssignmentDate_NYDC = getdate()
										Set 	@CarrierStartDate_NYDC = @datEffDate
									END
								ELSE IF	@blnUseFlag = 1
									BEGIN
										if @datcyCoverageEndDate is NOT NULL
											Begin
												Set @CoverageBeginDate_NYDC = @datEffDate
												Set @CarrierStartDate_NYDC = @datEffDate
											End
										Else
											Begin
												Set @CoverageBeginDate_NYDC = @datCovBeginDate_DC
												Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
											End

										SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
																			Case When (@ProductStartDate_ADC is null) then @datEffDate 
																					Else @ProductStartDate_ADC End
																		Else @ProductStartDate_DC End

										SET @PriorCoverageMonth_NYDC = @PriorCoverageMonth_DC
												
                   								IF (@SameCovFlag = 0 and @datcyCoverageEndDate is NULL)
											BEGIN
												SET @CoverageChangeDate_NYDC = @datCovChangeDate_DC
												SET @AssignmentDate_NYDC = @AssignmentDate_DC
											END
	                    							ELSE
											BEGIN
												SET @CoverageChangeDate_NYDC = @datEffDate
												SET @AssignmentDate_NYDC = getdate()
											END							
										
									END
								ELSE IF @blnUseFlag = 2
									BEGIN
										if @datcyCoverageEndDate is NOT NULL
											Begin
												Set @CoverageBeginDate_NYDC = @datEffDate
												Set @CarrierStartDate_NYDC = @datEffDate
											End
										Else
											Begin
												Set @CoverageBeginDate_NYDC = @datCovBeginDate_ADC
												Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
											End
									
										SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
																			Case When (@ProductStartDate_ADC is null) then @datEffDate 
																						Else @ProductStartDate_ADC End
																		Else @ProductStartDate_DC End

										SET @PriorCoverageMonth_NYDC = @PriorCoverageMonth_ADC

										IF (@SameCovFlag = 0 and @datcyCoverageEndDate is NULL)
											BEGIN
												SET @CoverageChangeDate_NYDC = @datCovChangeDate_ADC
												SET @AssignmentDate_NYDC = @AssignmentDate_ADC
											END
										ELSE
											BEGIN
												SET @CoverageChangeDate_NYDC = @datEffDate
												SET @AssignmentDate_NYDC = getdate()
											END
									END
							END
						ELSE
							BEGIN
								IF @SameOptionFlag = 1
									BEGIN
										SET @CoverageBeginDate_NYDC = @datEffDate
                								SET @CoverageChangeDate_NYDC = @datEffDate
										SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
																				Case When (@ProductStartDate_ADC is null) then @datEffDate 
																						Else @ProductStartDate_ADC End
																		Else @ProductStartDate_DC End
										SET @PriorCoverageMonth_NYDC = 0
										SET @AssignmentDate_NYDC = getdate()
										-- Check if Carrier is same if not then change carrierstartdate
										Select @OldCarriersID = CarriersID from Options Where OptionsID = @CYOptionsID									
										Select @NewCarriersID = CarriersID from NextYearOptions Where OptionsID = @OptionsID_NYDC

										If (@OldCarriersID <> @NewCarriersID) OR (@datcyCoverageEndDate is NOT NULL)
											Set @CarrierStartDate_NYDC = @datEffDate
										Else
											Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
									END
							END				

						SET @PCPName1_NYDC = @PCPName1
            					SET @PCPName2_NYDC = @PCPName2
						SET @EstPCP1_NYDC = @EstPCP1
						SET @EstPCP2_NYDC = @EstPCP2
						SET @CoverageEndDate_NYDC = Null
						Set 	@CarrierTerminationDate_NYDC = Null
						Set @ProdOptCovTerminationDate_NYDC = Null
					END
					
					If len(@IsCoveredForOE) > 0
						Begin
							UPDATE NextYearDependentCoverage
							SET	DependentsID = @DependentsID_NYDC,
									ProductStartDate = @ProductStartDate_NYDC,
									CoverageBeginDate = CONVERT(SMALLDATETIME,@CoverageBeginDate_NYDC),
									CoverageChangeDate = CONVERT(SMALLDATETIME,@CoverageChangeDate_NYDC),
									CoverageEndDate = CONVERT(SMALLDATETIME,@CoverageEndDate_NYDC),
									TerminationAssignmentDate = Null,
									PseudoSSN = @PseudoSSN_NYDC,
									eeElectionTypeID = @eeElectionTypeID_NYDC,
									eeEventID = @eeEventID_NYDC,
									EventDate = CONVERT(SMALLDATETIME,@EventDate_NYDC),
									PCPName1 = @PCPName1_NYDC,
									PCPName2 = @PCPName2_NYDC,
									EstPCP1Patient = @EstPCP1_NYDC,
									EstPCP2Patient = @EstPCP2_NYDC,
									AssignmentDate = @AssignmentDate_NYDC,
									OverageCoverageFlag = @OverageCoverageFlag_NYDC,
									PriorCoverageMonth = @PriorCoverageMonth_NYDC,
									EmployerKey = @EmployerKey_NYDC,
									DataChangeDate = CONVERT(SMALLDATETIME,@DataChangeDate_NYDC),
									AuditLogonID = @AuditLogonID_NYDC,
									CarrierTerminationDate = convert(smalldatetime,@CarrierTerminationDate_NYDC),
									ProdOptCovTerminationDate = Convert(smalldatetime,@ProdOptCovTerminationDate_NYDC),
									CarrierStartDate =  @CarrierStartDate_NYDC,
									ProductsID = @ProductsID,
									OptionsID = @OptionsID_NYDC,
									eeCoverageLevelsID = @eeCoverageLevelsID_NYDC
							WHERE DependentCoveragesID = @DependentCoveragesID_NYDC
							
							SELECT @intCode = @@ERROR	
						End
			END
		ELSE
		BEGIN
			IF @IsCoveredForOE = 'False'
				BEGIN
					SET @intCode = 0
					RETURN	
				END
			ELSE
				BEGIN

					IF DATEDIFF(DAY, @datNYPlanStartDate_Emp, @datEffectiveDate) > 0
	       					SET @datEffDate = @datEffectiveDate
	     				ELSE
						SET @datEffDate = @datNYPlanStartDate_Emp
      							
      			
					IF @SameOptionFlag = 0 
						BEGIN
							IF @blnUseFlag = 0 
								BEGIN
									SET @CoverageBeginDate_NYDC = @datEffDate
			                    				SET @CoverageChangeDate_NYDC = @datEffDate
									--SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
									----									Case When (@ProductStartDate_ADC is null) then @datEffDate 
									--										Else @ProductStartDate_ADC End
									--								Else @ProductStartDate_DC End
									SET @PriorCoverageMonth_NYDC = 0
									SET @AssignmentDate_NYDC = getdate()
									Set @CarrierStartDate_NYDC = @datEffDate
								END
							ELSE IF @blnUseFlag = 1
								BEGIN
									IF @datcyCoverageEndDate IS NOT NULL										
										Begin
											SET @CoverageBeginDate_NYDC = @datEffDate
											Set @CarrierStartDate_NYDC = @datEffDate
										End
									ELSE
										Begin
											SET @CoverageBeginDate_NYDC = @datCovBeginDate_DC
											Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
										End

									SET @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
																		Case When (@ProductStartDate_ADC is null) then @datEffDate 
																			Else @ProductStartDate_ADC End
																	Else @ProductStartDate_DC End

									SET @PriorCoverageMonth_NYDC = @PriorCoverageMonth_DC

									IF (@SameCovFlag = 0 and @datcyCoverageEndDate is NULL)
										BEGIN
											SET @CoverageChangeDate_NYDC = @datCovChangeDate_DC
											SET @AssignmentDate_NYDC = @AssignmentDate_DC
										END
									ELSE
										BEGIN
											SET @CoverageChangeDate_NYDC = @datEffDate
											SET @AssignmentDate_NYDC = getdate()
										END							

								END
							ELSE IF @blnUseFlag = 2
								BEGIN
									IF @datcyCoverageEndDate IS NOT NULL										
										Begin
											SET @CoverageBeginDate_NYDC = @datEffDate
											Set @CarrierStartDate_NYDC = @datEffDate
										End
									ELSE
										Begin
											SET @CoverageBeginDate_NYDC = @datCovBeginDate_ADC
											Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
										End
									--SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
									--									Case When (@ProductStartDate_ADC is null) then @datEffDate 
									--										Else @ProductStartDate_ADC End
									--								Else @ProductStartDate_DC End
									SET @PriorCoverageMonth_NYDC = @PriorCoverageMonth_ADC

									IF (@SameCovFlag = 0 and @datcyCoverageEndDate is NULL)
										BEGIN
											SET @CoverageChangeDate_NYDC = @datCovChangeDate_ADC
											SET @AssignmentDate_NYDC = @AssignmentDate_ADC
										END
									ELSE
										BEGIN
											SET @CoverageChangeDate_NYDC = @datEffDate
											SET @AssignmentDate_NYDC = getdate()
										END
									
								END
						END
					ELSE
						BEGIN
							IF @SameOptionFlag = 1
								BEGIN
									SET @CoverageBeginDate_NYDC = @datEffDate
                							SET @CoverageChangeDate_NYDC = @datEffDate
									--SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
									--									Case When (@ProductStartDate_ADC is null) then @datEffDate 
									--										Else @ProductStartDate_ADC End
									--								Else @ProductStartDate_DC End
									SET @PriorCoverageMonth_NYDC = 0
									SET @AssignmentDate_NYDC = getdate()
									
									Select @OldCarriersID = CarriersID from Options Where OptionsID = @CYOptionsID									
									Select @NewCarriersID = CarriersID from NextYearOptions Where OptionsID = @OptionsID_NYDC
									
									If (@OldCarriersID <> @NewCarriersID) OR (@datcyCoverageEndDate is not null)
										Set @CarrierStartDate_NYDC = @datEffDate
									Else
										Set @CarrierStartDate_NYDC = @datCYCarrierStartDate
								END				
						END

					SET @PCPName1_NYDC = @PCPName1
            				SET @PCPName2_NYDC = @PCPName2
					SET @EstPCP1_NYDC = @EstPCP1
					SET @EstPCP2_NYDC = @EstPCP2
					SET @DependentsID_NYDC = @DependentsID
            				SET @eeEventID_NYDC = @eeEventID
	    				SET @EventDate_NYDC = @EventDate
        	    			SET @eeElectionTypeID_NYDC = 1
            				SET @AuditLogonID_NYDC = @AuditLogonID
            				Set	@ProdOptCovTerminationDate_NYDC = Null
            				Set @CarrierTerminationDate_NYDC = Null
            				
					SELECT @ProductStartDate_NYDC = Case When (@ProductStartDate_DC is NULL) Then 
															Case When (@ProductStartDate_ADC is null) then @datEffDate 
																Else @ProductStartDate_ADC End
														Else @ProductStartDate_DC End

					SET @CoverageEndDate_NYDC = null
					--SELECT @DependentCoveragesID_NYDC = ISNULL(MAX(DependentCoveragesID)+1, 1) FROM NextYearDependentCoverage
					
					Exec stp_S_NewID 9,1,0,0,0,@DependentsID_NYDC,@PersonsCoverageID_NYDC,@AuditLogonID_NYDC,@DependentCoveragesID_NYDC output
					
					INSERT INTO NextYearDependentCoverage 
						(
							DependentCoveragesID,
							DependentsID,
							PersonsCoverageID,
							EmployersID,
							ProductStartDate,
							CoverageBeginDate,
							CoverageChangeDate,
							CoverageEndDate,
							TerminationAssignmentDate,
							PseudoSSN,
							eeElectionTypeID,
							eeEventID,
							EventDate,
							PCPName1,
							PCPName2,
							EstPCP1Patient,
							EstPCP2Patient,
							AssignmentDate,
							OverageCoverageFlag,
							PriorCoverageMonth,
							ReasonID,
							ReasonText,
							EmployerKey,
							DataChangeDate,
							AuditLogonID,
							ProductsID,
							OptionsID,
							eeCoverageLevelsID,
							CarrierStartDate,
							CarrierTerminationDate,
							ProdOptCovTerminationDate
						)
					VALUES
						(	
							@DependentCoveragesID_NYDC,
							@DependentsID_NYDC,
							@PersonsCoverageID_NYDC,
							@EmployersID,
							@ProductStartDate_NYDC,
							CONVERT(SMALLDATETIME, @CoverageBeginDate_NYDC),
							CONVERT(SMALLDATETIME, @CoverageChangeDate_NYDC),
							CONVERT(SMALLDATETIME, @CoverageEndDate_NYDC),
							Null,
							@PseudoSSN_NYDC,
							@eeElectionTypeID_NYDC,
							@eeEventID_NYDC,
							CONVERT(SMALLDATETIME,@EventDate_NYDC),	
							@PCPName1_NYDC,	
							@PCPName2_NYDC,	
							@EstPCP1_NYDC,
							@EstPCP2_NYDC,
							@AssignmentDate_NYDC,
							@OverageCoverageFlag_NYDC,
							@PriorCoverageMonth_NYDC,
							Null,
							Null,
							@EmployerKey_NYDC,
							CONVERT(SMALLDATETIME,@DataChangeDate_NYDC),
							@AuditLogonID_NYDC,
							@ProductsID,
							@OptionsID_NYDC,
							@eeCoverageLevelsID_NYDC,
							@CarrierStartDate_NYDC,
							@CarrierTerminationDate_NYDC,
							@ProdOptCovTerminationDate_NYDC
						)
					SELECT @intCode = @@ERROR

					UPDATE	Dependents
					SET		VerificationFlag = 0,
							VerificationChangeDate = getdate(),
							AuditLogonID = @AuditLogonID_NYDC
					WHERE	DependentsID = @DependentsID_NYDC
							AND VerificationFlag = 2
				END		
		END                                 
	END

GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
