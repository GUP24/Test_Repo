IF EXISTS (SELECT * FROM SYSOBJECTS 
		WHERE ID = OBJECT_ID(N'[dbo].[Stp_CalculateNYVolumeForSalaryCorridor]') 
AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)

DROP PROCEDURE [dbo].[Stp_CalculateNYVolumeForSalaryCorridor]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/**************************************************************************************************
FOR:		Stp_CalculateNYVolumeForSalaryCorridor
CAMPUS VERSION: 5.0
DATE CREATED:	[9/6/2003]
AUTHOR: 	[Subhash Darisipudi]
Purpose:	Salary Corridor is only considered when the Option does not change for next year and 
coverage volume in the next year has increased due to salary increase. If the current coverage volume 
has an approved amount exceeding GI the new approved amount can be increased to the current + salary corridor
without EOI. #4698

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
____________________________________________________________________________________________________
8/30/2004	subhash		add'l variables; used in object
****************************************************************************************************/
CREATE PROCEDURE dbo.Stp_CalculateNYVolumeForSalaryCorridor
(
	@intPersonsID int,    
	@intEmployersID int,
	@intProductsID int,
	@SalaryCorridor Decimal(18,2),
	@CYApprovedVolume Decimal(18,2),
	@CYPendingVolume Decimal(18,2),
	@NewEOIVolume Decimal(18,2),
	@NYApprovedVolume Decimal(18,2) OUTPUT,
	@NYPendingVolume Decimal(18,2) OUTPUT,
	@intEOIFlag int OUTPUT
)
AS

SET NOCOUNT ON
/* Test code
Declare @intPersonsID int,    
	@intEmployersID int,
	@intProductsID int,
	@SalaryCorridor Decimal(18,2),
	@CYApprovedVolume Decimal(18,2),
	@CYPendingVolume Decimal(18,2),
	@NewEOIVolume Decimal(18,2),
	@NYApprovedVolume Decimal(18,2),
	@NYPendingVolume Decimal(18,2),
	@intEOIFlag int
Select @intPersonsID =,    
	@intEmployersID =,
	@intProductsID =,
	@SalaryCorridor = 0,
	@CYApprovedVolume =,
	@CYPendingVolume = 0,
	@NewEOIVolume =,

*/
Declare @NYGuaranteedIssue Decimal(18,2), @NYGuaranteedIssueSalMultiple int
Declare @SalaryTypesID int, @fltCySalaryValue decimal(18,2), @fltNySalaryValue decimal(18,2), @EOIProcessFlag int

--Ny Salary
Select 	@SalaryTypesID = SalaryTypesID, @SalaryCorridor = SalaryCorridor, @NYGuaranteedIssue = GuaranteedIssue, 
	@EOIProcessFlag = EOIProcessFlag
from 	NextYearProducts where ProductsID = @intProductsID
exec STP_GetSalaryValueBySalaryType @intPersonsID, @SalaryTypesID, 1, @fltNySalaryValue output
--Cy Salary
Select @SalaryTypesID = SalaryTypesID from Products where ProductsID = @intProductsID
exec STP_GetSalaryValueBySalaryType @intPersonsID, @SalaryTypesID, 0, @fltCySalaryValue output

set @intEOIFlag = 0
If @fltNySalaryValue != @fltCySalaryValue --And @EOIProcessFlag = 3 --GI as Approved
Begin
	IF @CYApprovedVolume >= @NewEOIVolume
	BEGIN
		Set @NYApprovedVolume = @NewEOIVolume
	END
	ELSE
	BEGIN
		-- this case may no longer be used in 5.6; no cy pending vol considered
		If IsNull(@CYPendingVolume,0) > 0 -- Pending Record exists
		Begin
			if @CYApprovedVolume < @NYGuaranteedIssue
			begin
				Set @NYApprovedVolume = @NYGuaranteedIssue
				Set @intEOIFlag = 1
			end
			else if @CYApprovedVolume >=  @NYGuaranteedIssue
			begin
				Set @NYApprovedVolume = @CYApprovedVolume
				Set @intEOIFlag = 1
			end
		End
		Else
		Begin
			IF @NewEOIVolume <= @CYApprovedVolume + isnull(@SalaryCorridor,0)
			BEGIN
				Set @NYApprovedVolume = @NewEOIVolume
			END
			ELSE
			BEGIN
				Set @NYApprovedVolume = @NYGuaranteedIssue
				If @NewEOIVolume > @NYGuaranteedIssue
				begin
					Set @intEOIFlag = 1
				end
			END
		End
	END
End
Else
Begin
	If (@fltNySalaryValue = @fltCySalaryValue) And (@NewEOIVolume > @CYApprovedVolume) And @EOIProcessFlag > 0
	Begin
		set @intEOIFlag = 1
	End
End

IF @intEOIFlag = 1
	Set @NYPendingVolume = @NewEOIVolume
ELSE
	Set @NYPendingVolume = 0



GO
SET QUOTED_IDENTIFIER  OFF SET ANSI_NULLS  ON 
GO

