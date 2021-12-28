
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CheckOptionEligible]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CheckOptionEligible]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Location and Zip Eligibility for Person and Option
CAMPUS VERSION: 4.5
DATE CREATED:	Sep 27th, 02
AUTHOR: 	sdarisipudi
DESCRIPTION	Do the Employer location, Home Zip, Work Zip and Override Zip eligibility 
		test for Person for current year and next year.
MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION

********************************************************************************/
CREATE PROCEDURE dbo.stp_CheckOptionEligible
(
@OptionsID int, @PersonsID int, @EmployersID int, @CYNYFlag int, @OptionEligible int OUTPUT
)

WITH ENCRYPTION
AS


/*
CYNYFlag
-----------------
0 -- Current Year Validation
1 -- Next Year Validation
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

If @CYNYFlag = 0	--Current Year
begin
	Select @HomeZipEligibiltyType = HomeZipEligibiltyType, @WorkZipEligibilityType = WorkZipEligibilityType, 
	@LocationZipEligibilityType = LocationZipEligibilityType from Options where OptionsID = @OptionsID and EmployersID = @EmployersID
end
Else If @CYNYFlag = 1	-- Next Year
begin
	Select @HomeZipEligibiltyType = HomeZipEligibiltyType, @WorkZipEligibilityType = WorkZipEligibilityType, 
	@LocationZipEligibilityType = LocationZipEligibilityType from NextYearOptions where OptionsID = @OptionsID and EmployersID = @EmployersID
end

-- ==========Check for Home Zip Code Eligibility===================
If (@HomeZipEligibiltyType = 0)
	set @CheckOptionEligible = 1
Else If @HomeZipEligibiltyType = 1  -- Check Option and Zip
begin
	select @cnt = count(*) from Options OP, EmployersZipCodesOptions EOP where OP.OptionsID = EOP.OptionsID 
	and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
	and EOP.EmployersZipCodes = @PersZIP and EOP.HomeWorkFlag = 0

        If @cnt = 0
		set @CheckOptionEligible = 0
        Else
		set @CheckOptionEligible = 1
end
Else If @HomeZipEligibiltyType = 2    -- Check Option and State
begin
	SELECT @cnt = COUNT(*) FROM Options OP INNER JOIN EmployersStateOptions ESO ON OP.OptionsID = ESO.OptionsID 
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
		select @cnt = count(*) from Options OP, EmployersZipCodesOptions EOP where OP.OptionsID = EOP.OptionsID 
		and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
		and EOP.EmployersZipCodes = @EmpZIP and EOP.HomeWorkFlag = 1

	        If @cnt = 0
			set @CheckOptionEligible = 0
        	Else
			set @CheckOptionEligible = 1
	end
	Else If @WorkZipEligibilityType = 2    -- Check Option and State
	begin
		SELECT @cnt = COUNT(*) FROM Options OP INNER JOIN EmployersStateOptions ESO ON OP.OptionsID = ESO.OptionsID 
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
			select @cnt = count(*) from Options OP, EmployersZipCodesOptions EOP where OP.OptionsID = EOP.OptionsID 
			and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and EOP.EmployersZipCodes = @OverrideZip and EOP.HomeWorkFlag = 0

		        If @cnt = 0
				set @CheckOptionEligible = 0
        		Else
				set @CheckOptionEligible = 1
		end
		Else If @HomeZipEligibiltyType = 2    -- Check Option and State
		begin
			SELECT @cnt = COUNT(*) FROM Options OP INNER JOIN EmployersStateOptions ESO ON OP.OptionsID = ESO.OptionsID 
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
			
			select @cnt = count(*) from Options OP, EmployersZipCodesOptions EOP where OP.OptionsID = EOP.OptionsID 
			and OP.EmployersID = EOP.EmployersID and OP.EmployersID = @EmployersID and OP.OptionsID = @OptionsID 
			and EOP.EmployersZipCodes = @OverrideZip and EOP.HomeWorkFlag = 1

		        If @cnt = 0
				set @CheckOptionEligible = 0
        		Else
				set @CheckOptionEligible = 1
		end
		Else If @WorkZipEligibilityType = 2    -- Check Option and State
		begin
			SELECT @cnt = COUNT(*) FROM Options OP INNER JOIN EmployersStateOptions ESO ON OP.OptionsID = ESO.OptionsID 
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
If @CYNYFlag = 0	-- CY
Begin
	If @CheckOptionEligible = 1
	begin
		If @LocationZipEligibilityType = 0
			set @CheckOptionEligible = 1
	        Else	
		begin
			select @cnt = count(*) from Options, EmployersLocationOptions where Options.OptionsID = EmployersLocationOptions.OptionsID 
			and EmployersLocationOptions.EmployersLocationID = @PersEmployerLocationID and Options.OptionsID = @OptionsID
		
			If @cnt = 0
				set @CheckOptionEligible = 0
			Else
				set @CheckOptionEligible = 1

	        End
	End
End
Else If @CYNYFlag = 1	-- NY
Begin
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
End

set @OptionEligible = isnull(@CheckOptionEligible,0)	-- OUTPUT


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[stp_CheckOptionEligible]  TO [eeCampus]
GO
