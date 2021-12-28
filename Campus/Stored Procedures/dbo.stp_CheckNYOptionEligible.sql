if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_CheckNYOptionEligible]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckNYOptionEligible]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************
FOR:		[Checking Next Year Option Eligibility]
CAMPUS VERSION: [5.0]
DATE CREATED:	[Jan 14th, 03]
AUTHOR: 	[sdarisipudi]

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
_______________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

***************************************************************************************/

CREATE PROCEDURE dbo.stp_CheckNYOptionEligible
(
@OptionsID int, @PersonsID int, @EmployersID int, @CYNYFlag int, @OptionEligible int OUTPUT
)

WITH ENCRYPTION
AS


/*
CYNYFlag
-----------------
1 -- Next Year
*/

Declare @HomeZipEligibiltyType int, @WorkZipEligibilityType int, @LocationZipEligibilityType int,  
	@EmpState varchar(2), @EmpZip varchar(10), @cnt int, @PersState varchar(2), @PersZip varchar(10),
	@OverrideEligibilityFlag int, @OverrideState varchar(2), @OverrideZip varchar(10), @PersEmployerLocationID int,
	@CheckOptionEligible int

-- Persons Details
Select @PersEmployerLocationID = P.EmployersLocationID, @PersState = P.State, @PersZip = left(P.Zip,5),@EmpState = EL.State, @EmpZip = left(EL.Zip,5),
@OverrideEligibilityFlag = P.OverrideEligibilityFlag, @OverrideState = P.OverrideState, @OverrideZip = left(P.OverrideZip, 5) 
from Persons P inner join EmployersLocation EL on P.EmployersLocationID = EL.EmployersLocationID and 
P.EmployersID = EL.EmployersID where P.PersonsID = @PersonsID

Select @HomeZipEligibiltyType = HomeZipEligibiltyType, @WorkZipEligibilityType = WorkZipEligibilityType, 
@LocationZipEligibilityType = LocationZipEligibilityType from NextYearOptions where OptionsID = @OptionsID and EmployersID = @EmployersID

-- ==========Check for Home Zip Code Eligibility===================
If (@HomeZipEligibiltyType = 0)
	set @CheckOptionEligible = 1
Else If @HomeZipEligibiltyType = 1  -- Check Option and Zip
begin
	select @cnt = count(*) from NextYearOptions OP, NextYearEmpZipCodesOpts EOP where OP.OptionsID = EOP.OptionsID 
	and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
	and EOP.EmployersZipCodes = @PersZIP and EOP.HomeWorkFlag = 0

        If @cnt = 0
		set @CheckOptionEligible = 0
        Else
		set @CheckOptionEligible = 1
end
Else If @HomeZipEligibiltyType = 2    -- Check Option and State
begin
	SELECT @cnt = COUNT(*) FROM NextYearOptions OP INNER JOIN NextYearEmpStateOpts ESO ON OP.OptionsID = ESO.OptionsID 
	and OP.EmployersID = ESO.EmployersID INNER JOIN eeStates ON ESO.eeStatesID = eeStates.eeStatesID 
	where OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
	and eeStates.State = @PersState and ESO.HomeWorkFlag = 0

       	If @cnt = 0
		set @CheckOptionEligible = 0
        Else
		set @CheckOptionEligible = 1
end

--  ==========Check for Work Zip Code Eligibility===================
If @CheckOptionEligible= 1
Begin
        If (@WorkZipEligibilityType = 0)
		set @CheckOptionEligible = 1
        Else If @WorkZipEligibilityType = 1  -- Check Option and Zip
	begin
		select @cnt = count(*) from NextYearOptions OP, NextYearEmpZipCodesOpts EOP where OP.OptionsID = EOP.OptionsID 
		and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
		and EOP.EmployersZipCodes = @EmpZIP and EOP.HomeWorkFlag = 1

	        If @cnt = 0
			set @CheckOptionEligible = 0
        	Else
			set @CheckOptionEligible = 1
	end
	Else If @WorkZipEligibilityType = 2    -- Check Option and State
	begin
		SELECT @cnt = COUNT(*) FROM NextYearOptions OP INNER JOIN NextYearEmpStateOpts ESO ON OP.OptionsID = ESO.OptionsID 
		and OP.EmployersID = ESO.EmployersID INNER JOIN eeStates ON ESO.eeStatesID = eeStates.eeStatesID 
		where OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
		and eeStates.State = @EmpState and ESO.HomeWorkFlag = 1

        	If @cnt = 0
			set @CheckOptionEligible = 0
        	Else
			set @CheckOptionEligible = 1
	end 
End

--  ======================Check Home and Work zip Eligibility with OverRide Zip and State Eligibility
If @CheckOptionEligible = 0
Begin
	If @OverrideEligibilityFlag = 1
	begin
		If @HomeZipEligibiltyType = 0
			set @CheckOptionEligible = 1
		Else If @HomeZipEligibiltyType = 1  -- Check Option and Zip
		begin
			select @cnt = count(*) from NextYearOptions OP, NextYearEmpZipCodesOpts EOP where OP.OptionsID = EOP.OptionsID 
			and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and EOP.EmployersZipCodes = @OverrideZip and EOP.HomeWorkFlag = 0

		        If @cnt = 0
				set @CheckOptionEligible = 0
        		Else
				set @CheckOptionEligible = 1
		end
		Else If @HomeZipEligibiltyType = 2    -- Check Option and State
		begin
			SELECT @cnt = COUNT(*) FROM NextYearOptions OP INNER JOIN NextYearEmpStateOpts ESO ON OP.OptionsID = ESO.OptionsID 
			and OP.EmployersID = ESO.EmployersID INNER JOIN eeStates ON ESO.eeStatesID = eeStates.eeStatesID 
			where OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and eeStates.State = @OverrideState and ESO.HomeWorkFlag = 0
	
	        	If @cnt = 0
				set @CheckOptionEligible = 0
        		Else
				set @CheckOptionEligible = 1
		end 
        end
    
	If @CheckOptionEligible  = 1
	begin
		If @WorkZipEligibilityType = 0 
			set @CheckOptionEligible = 1
                Else If @WorkZipEligibilityType = 1  -- Check Option and Zip
		begin
			
			select @cnt = count(*) from NextYearOptions OP, NextYearEmpZipCodesOpts EOP where OP.OptionsID = EOP.OptionsID 
			and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and EOP.EmployersZipCodes = @OverrideZip and EOP.HomeWorkFlag = 1

		        If @cnt = 0
				set @CheckOptionEligible = 0
        		Else
				set @CheckOptionEligible = 1
		end
		Else If @WorkZipEligibilityType = 2    -- Check Option and State
		begin
			SELECT @cnt = COUNT(*) FROM NextYearOptions OP INNER JOIN NextYearEmpStateOpts ESO ON OP.OptionsID = ESO.OptionsID 
			and OP.EmployersID = ESO.EmployersID INNER JOIN eeStates ON ESO.eeStatesID = eeStates.eeStatesID 
			where OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and eeStates.State = @OverrideState and ESO.HomeWorkFlag = 1
	
	        	If @cnt = 0
				set @CheckOptionEligible = 0
			Else
				set @CheckOptionEligible = 1
		End
	End
End

-- ==========Check for Employer location Eligibility===================
If @CheckOptionEligible = 1
begin
	If @LocationZipEligibilityType = 0
		set @CheckOptionEligible = 1
        Else	
	begin
		select @cnt = count(*) from NextYearOptions NYO, NextYearEmpLocationOptions NYELO where NYO.OptionsID = NYELO.OptionsID 
		and NYELO.EmployersLocationID = @PersEmployerLocationID and NYO.OptionsID = @OptionsID
	
		If @cnt = 0
			set @CheckOptionEligible = 0
		Else
			set @CheckOptionEligible = 1
        End
End

set @OptionEligible = isnull(@CheckOptionEligible,0)	-- OUTPUT




GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_CheckNYOptionEligible]  TO [eeCampus]
GO
