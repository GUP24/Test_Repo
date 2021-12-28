if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetDependentCoverageAndAllocationStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetDependentCoverageAndAllocationStatus]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Stp_GetDependentCoverageAndAllocationStatus
DATE CREATED:	04/06/2002
AUTHOR: 	Pradeep Kumar
DESCRIPTION:	Will return Dependent and Benficiary Coverage and Allocation status 
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/06/02	Subhash		Procedure Encrypted
03/18/2003	Pradeep		Introduce the logic for Previously has Percentage 
				Allocation.
11/10/2003	yogesh			changed flag from 2 to 11 in case there is rec in NYDEPCvg but not in DEpCvg or ben in 
							isben = 3 case
12/16/2003	yogesh			in case there is a future effective record that has been termed the dependent can be deleted, this was 
							because the flag passed back was set to 1 i.e not covered rather than 4  i.e previously covered.
4/7/2006	Carlis		TD #5630 
********************************************************************************/
CREATE PRocedure dbo.Stp_GetDependentCoverageAndAllocationStatus
(
@DependentsID int, @StatusFlag int output
)

as

SET NOCOUNT ON

--Begin Test Data
--Declare @DependentsID int, @StatusFlag int 
--SET @DependentsID = 1172204
--End Test Data

Declare @IsBen int
Declare @RetCountBen int
Declare @RetCountApp int
Declare @RetCountDep int
Declare @RetCountNext int
Declare @RetCountBenNY int 
Declare @RetCountBenPre int
Declare @AppCCD smalldatetime
Declare @AppCED smallDatetime
Declare @dcCCD smallDatetime
Declare @dcCED smalldatetime
Declare @nCCD smalldatetime
Declare @nCED smallDatetime
Declare @BenPerFlag int

Set @StatusFlag = 0
Select @IsBen = IsBeneficiary from Dependents where DependentsID = @DependentsID
if @IsBen = 1 -- Beneficiary ony
	Begin
		set @RetCountBen = 0

		-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
		select 	@RetCountBen = count(*) 
		from 	BeneficiaryCoveragePercents bcp
			LEFT JOIN PersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
			LEFT JOIN appPersonCoverage apc on bcp.PersonsID = apc.PersonsID AND bcp.ProductsID = apc.ProductsID
			LEFT JOIN pendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
		where 	DependentsID = @DependentsID 
			and IsPrimary < 2
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
			AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
			AND (pc.PersonsCoverageID IS NOT NULL
				OR apc.PersonsCoverageID IS NOT NULL
				OR ppc.PersonsCoverageID IS NOT NULL)

		-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
		select 	@RetCountBenPre = count(*) 
		from 	BeneficiaryCoveragePercents bcp
			LEFT JOIN PersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
			LEFT JOIN appPersonCoverage apc on bcp.PersonsID = apc.PersonsID AND bcp.ProductsID = apc.ProductsID
			LEFT JOIN pendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
		where 	DependentsID = @DependentsID 
			and IsPrimary = 2
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
			AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
			AND (pc.PersonsCoverageID IS NOT NULL
				OR apc.PersonsCoverageID IS NOT NULL
				OR ppc.PersonsCoverageID IS NOT NULL)

		if @RetCountBen > 0
			Begin
			set @StatusFlag = 14 -- Has Percentage Allocation
			return
			end
		else
			Begin

				-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
				select 	@RetCountBenNY = count(*) 
				from 	NextYearBenCvgPer bcp
					LEFT JOIN NextYearPersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
					LEFT JOIN NextYearPendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
				where 	DependentsID = @DependentsID 
					AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
					AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
					AND (pc.PersonsCoverageID IS NOT NULL
						OR ppc.PersonsCoverageID IS NOT NULL)

				if @RetCountBenNY > 0
					Begin
					Set @StatusFlag = 14 -- Has Percentage Allocation
					return
					end
				else
					begin
					if @RetCountBenPre > 0
						Begin
						set @StatusFlag = 19 -- Has Previous Percentage Allocation
						return
						End
					Else
						Begin
						set @StatusFlag = 3 -- No Percentage Allocation
						return
						End
					end
			end
	end	
else if @IsBen = 2 -- Dependent Only
	Begin
		set @RetCountApp = 0
		set @RetCountNext = 0
		select @RetCountNext = count(*) from NextYearDependentCoverage where DependentsID = @DependentsID
		select @RetCountApp = count(*) from AppDependentCoverage where DependentsID = @DependentsID
		--Select '@RetCountNext', @RetCountNext, '@RetCountApp', @RetCountApp
		if @RetCountApp > 0 and @RetCountNext > 0
			Begin
				Select top 1 @appCCD = CoverageChangeDate , @appCED = CoverageEndDate from AppDependentCoverage 
					where DependentsID = @DependentsID order by SaveOrder Desc
				if @appCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate 
									from DependentCoverage where DependentsID = @DependentsID
								if @dcCED is null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 4 -- Previously Covered
										return
									End
							end
						else
							Begin
								Select @nCCD = CoverageChangeDate , @nCED = CoverageEndDate from 
									NextYearDependentCoverage where DependentsID = @DependentsID
								if @nCED is not null
									Begin
										set @StatusFlag = 1 --Not Covered
										return
									End
								else
									Begin
										set @StatusFlag = 6 -- Future Covered
										return
									End
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from 
									DependentCoverage where DependentsID = @DependentsID
								if @dcCED is  null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 6 -- Future Covered
										return
									End
							end
						else
							Begin
								set @StatusFlag = 6 -- Future Covered
								return
							End
					end
			end
		else if @RetCountApp > 0 and @RetCountNext = 0
			Begin
				Select top 1 @appCCD = CoverageChangeDate , @appCED = CoverageEndDate from 
					AppDependentCoverage where DependentsID = @DependentsID order by SaveOrder Desc
				if @appCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from 
									DependentCoverage where DependentsID = @DependentsID
								if @dcCED is null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 4 -- Previously Covered
										return
									End
							end
						else
							Begin
								set @StatusFlag = 4 -- Not Covered, changed to Previously covered as there is a Coverage End Date on the 
													-- AppDependentCoverage Record and no record in the DependentCoverage table. So
													-- future effective dependent record has been termed.see ttweb 5276 additional comments 
								return
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
									where DependentsID = @DependentsID
								if @dcCED is not null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 6 -- Future Covered
										return
									End
							end
						else
							Begin
								set @StatusFlag = 6 -- Future Covered
								return
							End
					end
			end
		else if @RetCountApp = 0 and @RetCountNext > 0
			Begin
				Select @nCCD = CoverageChangeDate , @nCED = CoverageEndDate from NextYearDependentCoverage 
					where DependentsID = @DependentsID
				if @nCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from 
									DependentCoverage where DependentsID = @DependentsID
								if @dcCED is null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 4 -- Previously Covered
										return
									End
							end
						else
							Begin
								set @StatusFlag = 6 -- Future Covered
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage where DependentsID = @DependentsID
								if @dcCED is  null
									Begin
										set @StatusFlag = 5 -- Currently Covered
										return
									End
								else
									Begin
										set @StatusFlag = 6 -- Future Covered
										return
									End
							end
						else
							Begin
								set @StatusFlag = 6 -- Future Covered
								return
							End
					end
			end
		if @RetCountApp = 0 and @RetCountNext = 0
			Begin
				Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
				if @RetCountDep > 0 
					Begin
						Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
							where DependentsID = @DependentsID
						if @dcCED is null
							Begin
								set @StatusFlag = 5 -- Currently Covered
								return
							End
						else
							Begin
								set @StatusFlag = 4 -- Previously Covered
								return
							End
					end
				else
					Begin
						set @StatusFlag = 1 -- Not Covered
						return
					End
			end
	end	
else if @IsBen = 3 -- Dependent and Beneficiary Both
	Begin

		set @RetCountBen = 0

		-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
		select 	@RetCountBen = count(*) 
		from 	BeneficiaryCoveragePercents bcp
			LEFT JOIN PersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
			LEFT JOIN appPersonCoverage apc on bcp.PersonsID = apc.PersonsID AND bcp.ProductsID = apc.ProductsID
			LEFT JOIN pendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
		where 	DependentsID = @DependentsID 
			and IsPrimary < 2
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
			AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
			AND (pc.PersonsCoverageID IS NOT NULL
				OR apc.PersonsCoverageID IS NOT NULL
				OR ppc.PersonsCoverageID IS NOT NULL)

		-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
		select 	@RetCountBenPre = count(*) 
		from 	BeneficiaryCoveragePercents bcp
			LEFT JOIN PersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
			LEFT JOIN appPersonCoverage apc on bcp.PersonsID = apc.PersonsID AND bcp.ProductsID = apc.ProductsID
			LEFT JOIN pendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
		where 	DependentsID = @DependentsID 
			and IsPrimary = 2
			AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
			AND (apc.CoverageEndDate IS NULL OR apc.CoverageEndDate > getdate())
			AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
			AND (pc.PersonsCoverageID IS NOT NULL
				OR apc.PersonsCoverageID IS NOT NULL
				OR ppc.PersonsCoverageID IS NOT NULL)

		if @RetCountBen > 0
			set @BenPerFlag = 1 -- Has Percentage Allocation
		else
			Begin
				-- Join to all coverage tables to make sure the beneficiary is a beneficiary on an active coverage
				select 	@RetCountBenNY = count(*) 
				from 	NextYearBenCvgPer bcp
					LEFT JOIN NextYearPersonCoverage pc on bcp.PersonsID = pc.PersonsID AND bcp.ProductsID = pc.ProductsID
					LEFT JOIN NextYearPendingPersCoverage ppc on bcp.PersonsID = ppc.PersonsID AND bcp.ProductsID = ppc.ProductsID
				where 	DependentsID = @DependentsID 
					AND (pc.CoverageEndDate IS NULL OR pc.CoverageEndDate > getdate())
					AND (ppc.CoverageEndDate IS NULL OR ppc.CoverageEndDate > getdate())
					AND (pc.PersonsCoverageID IS NOT NULL
						OR ppc.PersonsCoverageID IS NOT NULL)

				if @RetCountBenNY > 0
					set @BenPerFlag = 1 -- Has Percentage Allocation
				else
					Begin
					if @RetCountBenPre > 0
						set @BenPerFlag = 2 -- Has Previous Percentage Allocation
					Else
						set @BenPerFlag = 0 -- No Percentage Allocation
					End
			End

		set @RetCountApp = 0
		set @RetCountNext = 0
		select @RetCountNext = count(*) from NextYearDependentCoverage where DependentsID = @DependentsID
		select @RetCountApp = count(*) from AppDependentCoverage where DependentsID = @DependentsID
		if @RetCountApp > 0 and @RetCountNext > 0
			Begin
				Select top 1 @appCCD = CoverageChangeDate , @appCED = CoverageEndDate from AppDependentCoverage 
					where DependentsID = @DependentsID order by SaveOrder Desc
				if @appCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
									where DependentsID = @DependentsID
								if @dcCED is null
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Currently Covered and Has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 10 -- Previously Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 11 -- Previously Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 17 -- Previously Covered and has Previous Percentage Allocation
												return
											End
									End
							end
						else
							Begin
								Select @nCCD = CoverageChangeDate , @nCED = CoverageEndDate from NextYearDependentCoverage 
									where DependentsID = @DependentsID
								if @nCED is not null
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 7 -- Not Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 2 -- Not Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 15 -- Not Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
												--Select '13'
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
												--Select '13'
												return
											End
									End
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage where DependentsID = @DependentsID
								if @dcCED is  null
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Currently Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
												--Select '131'
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
												--Select '131'
												return
											End
									End
							end
						else
							Begin
								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
										--Select '132'
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
										--Select '132'
										return
									End
							End
					end
			end
		else if @RetCountApp > 0 and @RetCountNext = 0
			Begin
				Select top 1 @appCCD = CoverageChangeDate , @appCED = CoverageEndDate from AppDependentCoverage 
					where DependentsID = @DependentsID order by SaveOrder Desc
				if @appCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
									where DependentsID = @DependentsID
								if @dcCED is null
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Currently Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 10 -- Previously Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 11 -- Previously Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 17 -- Previously Covered and has Previous Percentage Allocation
												return
											End
									End
							end
						else
							Begin
								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 7 -- Never Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 2 -- Never Covered and No Percentage Allocation
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 15 -- Never Covered and has Previous Percentage Allocation
										return
									End
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
									where DependentsID = @DependentsID
								if @dcCED is  null
									Begin

										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Currently Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin

										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
												--Select '133'
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 18 -- Future Covered and has Previous  Percentage Allocation
												--Select '133'
												return
											End
									End
							end
						else
							Begin
								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
										--Select '134'
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
										--Select '134'
										return
									End
							End
					end
			end
		else if @RetCountApp = 0 and @RetCountNext > 0
			Begin
				Select @nCCD = CoverageChangeDate , @nCED = CoverageEndDate from NextYearDependentCoverage 
					where DependentsID = @DependentsID
				if @nCED is not null
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
								where DependentsID = @DependentsID
								if @dcCED is null
									Begin
	
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Current Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Current Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 16 -- Current Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin
										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 10 -- Previously Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 11 -- Previously Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 17 -- Previously Covered and has Previous Percentage Allocation
												return
											End
									End
							end
						else
							Begin
								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 7 -- Never Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 11 -- previously Covered and No Percentage Allocation changed status ttweb 5276
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 15 -- Never Covered and has Previous Percentage Allocation
										return
									End
							End
					end
				else
					Begin
						Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
						if @RetCountDep > 0 
							Begin
								Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
								where DependentsID = @DependentsID
								if @dcCED is  null
									Begin

										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 8 -- Currently Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
												return
											End
									End
								else
									Begin

										if @BenPerFlag = 1
											Begin
												set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
												return
											End
										else if @BenPerFlag = 0
											Begin
												set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
												--Select '136'
												return
											End
										else if @BenPerFlag = 2
											Begin
												set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
												--Select '136'
												return
											End
									End
							end
						else
							Begin
								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 12 -- Future Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 13 -- Future Covered and No Percentage Allocation
										--Select '137'
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 18 -- Future Covered and has Previous Percentage Allocation
										--Select '137'
										return
									End
							End
					end
			end
		if @RetCountApp = 0 and @RetCountNext = 0
			Begin
				Select @RetCountDep = count(*) from DependentCoverage where DependentsID = @DependentsID
				if @RetCountDep > 0 
					Begin
						Select @dcCCD = CoverageChangeDate , @dcCED = CoverageEndDate from DependentCoverage 
						where DependentsID = @DependentsID
						if @dcCED is null
							Begin

								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 8 -- Currently Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 9 -- Currently Covered and No Percentage Allocation
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 16 -- Currently Covered and has Previous Percentage Allocation
										return
									End
							End
						else
							Begin

								if @BenPerFlag = 1
									Begin
										set @StatusFlag = 10 -- Previously Covered and has Percentage Allocation
										return
									End
								else if @BenPerFlag = 0
									Begin
										set @StatusFlag = 11 -- Previously Covered and No Percentage Allocation
										return
									End
								else if @BenPerFlag = 2
									Begin
										set @StatusFlag = 17 -- Previously Covered and has Previous Percentage Allocation
										return
									End
							End
					end
				else
					Begin
						if @BenPerFlag = 1
							Begin
								set @StatusFlag = 7 -- Never Covered and has Percentage Allocation
								return
							End
						else if @BenPerFlag = 0
							Begin
								set @StatusFlag = 2 -- Never Covered and No Percentage Allocation
								return
							End
						else if @BenPerFlag = 2
							Begin
								set @StatusFlag = 15 -- Never Covered and has Previous Percentage Allocation
								return
							End
					End
			end
	end	


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


