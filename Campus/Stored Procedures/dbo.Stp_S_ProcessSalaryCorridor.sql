if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_S_ProcessSalaryCorridor]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_S_ProcessSalaryCorridor]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_S_ProcessSalaryCorridor
@iPersonsID int,
@iProductsID int,
@iOldOptionsID int,
@dOldVolume decimal(18,2),
@iNewOptionsID int,
@dNewVolume decimal(18,2),
@dGI decimal(18,2),
@dSalaryCorridor decimal(18,2),
@EffDate smalldatetime,
@iCYNYProcFlag int,
@dNewApprovedVolume decimal(18,2) OUTPUT,
@dNewEOIVol decimal(18,2) OUTPUT,
@iCheckPendEOIRecForDel int OUTPUT

AS

/********************************************************************************
FOR:		Evaluating Salary Corridor for Volume type products
CAMPUS VERSION: [6.5]
DATE CREATED:	[03/14/2005]
AUTHOR: 	[Subhash Darisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
11/11/05	sdarisipudi	This process is currently only used by the procedure Stp_I_ContinueMyBenefitsByProduct
				#5103: change made to consider cy salary as old salary at stp_S_PersonSalaryChanges

********************************************************************************/
/* -- Test Code
Declare 
@iPersonsID int,
@iProductsID int,
@iOldOptionsID int,
@dOldVolume decimal(18,2),
@iNewOptionsID int,
@dNewVolume decimal(18,2),
@dGI decimal(18,2),
@dSalaryCorridor decimal(18,2),
@EffDate smalldatetime,
@iCYNYProcFlag int,
@dNewApprovedVolume decimal(18,2),
@dNewEOIVol decimal(18,2),
@iCheckPendEOIRecForDel int

Select
@iPersonsID = ,
@iProductsID =,
@iOldOptionsID =,
@dOldVolume =,
@iNewOptionsID =,
@dNewVolume =,
@dGI =,
@dSalaryCorridor =,
@EffDate =,
@iCYNYProcFlag = 1

*/ -- end of Test Code


Declare @today varchar(10), @lastday varchar(10), @SalMultiple decimal(18,2), @OldSalary decimal(18,2), @NewSalary decimal(18,2), @CurrentSalary decimal(18,2), 
	@SalaryDiff decimal(18,2), @SalCorrAppVol decimal(18,2), @SalMultiVolume decimal(18,2), @iCYRoundingVolRuleID int, @NewNYSalary decimal(18,2)

Set @dNewApprovedVolume = 0
Set @dNewEOIVol = 0
Set @iCheckPendEOIRecForDel = 0

SET NOCOUNT ON

If @dNewVolume > @dGI
	BEGIN
		If @dNewVolume > @dOldVolume
			Begin
				If @iNewOptionsID = @iOldOptionsID
					begin
						Select @SalMultiple = SalaryMultiple from Options where Optionsid = @iOldOptionsID
						If isnull(@SalMultiple,0) > 0 
							Begin
								set @lastday = convert (varchar(10),@EffDate,101)
								set @today = convert(varchar(10),getdate(),101)
								Create table #tmp (OldSalary decimal(18,2), NewSalary Decimal(18,2), CurrentSalary Decimal(18,2), SalaryDiff Decimal(18,2))

								Insert into #tmp (OldSalary, NewSalary, CurrentSalary, SalaryDiff) -- CY
									exec stp_S_PersonSalaryChanges @lastday, @today, @iPersonsID, @iProductsID, 0,1
								select @OldSalary = OldSalary, @NewSalary = NewSalary, @CurrentSalary = CurrentSalary, @SalaryDiff = SalaryDiff from #tmp
								delete from #tmp -- clean temp
								Insert into #tmp (OldSalary, NewSalary, CurrentSalary, SalaryDiff) -- NY
									exec stp_S_PersonSalaryChanges @lastday, @today, @iPersonsID, @iProductsID, 1,1

								select @NewNYSalary = CurrentSalary from #tmp

								If ((@NewSalary - @OldSalary) < 0 And @iCYNYProcFlag = 0) OR ((@NewNYSalary - @CurrentSalary) < 0 And @iCYNYProcFlag = 1) -- salary decrease: set the flag to delete EOI rec if required
									begin
										set @iCheckPendEOIRecForDel = 1 -- to delete EOI rec
										set @dNewApprovedVolume = isnull(@dNewVolume,0)  -- to compare with EOI volume
									end

								Set @SalMultiVolume = @SalMultiple * @CurrentSalary
								Select @iCYRoundingVolRuleID = RoundingVolumeRuleID from Products where ProductsID = @iProductsID
								If isnull(@iCYRoundingVolRuleID,0) > 0 and @SalMultiVolume > 0
									Exec Stp_RoundingValue @SalMultiVolume,@iCYRoundingVolRuleID,@SalMultiVolume output

								If @dOldVolume = @SalMultiVolume -- same volume
									Begin
										Set @SalCorrAppVol = @dOldVolume + @dSalaryCorridor
										If @SalCorrAppVol >= @dNewVolume
											Begin
												set @dNewApprovedVolume = @dNewVolume
												Set @dNewEOIVol = 0
											End
										Else
											Begin
												set @dNewApprovedVolume = @SalCorrAppVol
												Set @dNewEOIVol = @dNewVolume
											End
									End
								Else  --Curr Appr'd volume not equal to Exact salary multiple
									Begin
										Set @dNewApprovedVolume = @dOldVolume
										Set @dNewEOIVol = @dNewVolume
									End

								drop table #tmp
							End -- end of @SalMultile
						Else
							Begin
								Set @dNewApprovedVolume = @dOldVolume
								Set @dNewEOIVol = 0
							End
					end -- end of @NewOptionsID = @OldOptionsID
				Else
					begin
						Set @dNewApprovedVolume = @dOldVolume
						Set @dNewEOIVol = 0
					end
			End -- end of @NewVolume > @OldVolume
		Else
			Begin
				Set @dNewApprovedVolume = @dNewVolume
				Set @dNewEOIVol = 0
			End
	END -- end of @NewVolume > @GI
Else
	BEGIN
		Set @dNewApprovedVolume = @dNewVolume
		Set @dNewEOIVol = 0
	END

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
