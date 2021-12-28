   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_ColonialValidateCovEndDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_ColonialValidateCovEndDate]
GO



CREATE PROCEDURE dbo.map_ColonialValidateCovEndDate
								(
								@intPersonsID			int,
								@intPersonsCoverageID	int,				
								@intProductsID			int,
								@dteCoverageEndDate		smalldatetime,
								@intRequireUpdate		int OUTPUT,
								@intAddOptOut			int OUTPUT,
								@intUpdOptOut			int OUTPUT
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE	@intOptOutOptionsID		int


--Validate that there is a Coverage EndDate on the file
IF	@dteCoverageEndDate IS NOT NULL
	BEGIN
	
		--Make sure the Person is not Terminated
		IF	(SELECT	TerminationDate
			FROM	Persons
			WHERE	PersonsID = @intPersonsID) IS NULL
			BEGIN
			
				--Check to see if the Coverage End Date is in the Future
				IF	@dteCoverageEndDate > GetDate()
					BEGIN
						--Future CoverageEndDate
						
						--Get the Opt Out OptionID
						SELECT	@intOptOutOptionsID = OptionsID
						FROM	Options
						WHERE	ProductsID = @intProductsID
						AND		OptOutFlag = 1
						
						--Check to see if there is a Future Coverage in the App Table
						IF NOT EXISTS (SELECT	*
										FROM	AppPersonCoverage
										WHERE	PersonsID = @intPersonsID
										AND		PersonsCoverageID = @intPersonsCoverageID
										AND		ProductsID = @intProductsID
										AND		OptionsID = @intOptOutOptionsID)
							BEGIN
								SET	@intAddOptOut = 1
							END
					END
				ELSE
					BEGIN
						--CoverageEndDate in the Past (or Present)
						SET	@intUpdOptOut = 1
					END
				
			END
	
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem With the procedure'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT  EXECUTE  ON [dbo].[map_ColonialValidateCovEndDate]  TO [eemapper]
GRANT  EXECUTE  ON [dbo].[map_ColonialValidateCovEndDate]  TO [eecampus]

GO
