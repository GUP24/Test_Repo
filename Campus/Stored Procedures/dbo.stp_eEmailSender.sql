if exists (SELECT * from sysobjects where id = object_id(N'[dbo].[stp_eEmailSender]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_eEmailSender]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/***********************************************************************************
MODIFICATION HISTORY

10/08/2001    	kbeke	Runs on scheduler. Checks for emails that need to be sent.
                   	Creates message from VALUES in db. 
11/19/2001    	kbeke	fixing ttweb 903, changed queries to use personsid also
                   	changed cursor to simple loop to reduce db load
04/18/2002    	kbeke	added a clause that if about to send email and @vRecipients IS Null or blank, 
        		send to EngSupport
05/01/2002    	kbeke 	V4.0  -  Added Persons Name, address, company name to the bottom of every email
            		as per revised V4.0 specs. 
                       	Added code for new Parameter @@EmployersID for revised spec of New Hire email
05/09/2002    	kbeke  	New email types:  Overage Dep Notification; Missing Dependent SSN
05/10/2002	kbeke	Added code for sending EmailTypeFlag = 1 (Contact Admin) emails
05/10/2002    	kbeke	Added an optional TestFlag for my testing purposes. If TestFlag = 1, send to techsupport. 
05/15/2002    	kbeke 	If EmailCustomMessage longer than 79 characters, EmailTmp was truncating it. The best fix was 
                    	to create a new EmailCustomTemp table to handle lines as long as 1000char.
06/02/2002    	sshortman Refactored SP to allow for an external email agent
10/10/2002    	kbeke 	making @vValue param longer to not cut off text - ttweb 2475
02/21/2003	Pradeep	Address all changes in database for Campus 5.0		 
08/25/2003    	kbeke	ttweb 4883 - a. Contact Ben Admin emails have the wrong "from" info in the message header.
                   		b. Contact Ben Admin emails always CC's the EE, even WHEN they don't check the box on the form. 
03/16/2004	yogesh	added new parameters for email type  = 18
03/29/2004	yogesh	included logic for email type = 19
04/27/2005	Carlis	Project 66-03 - Email Cleanup
08/15/2005	Carlis	Project 66-34 - Remove the persons address from the email.
11/14/2007	Subhash	Update "Contact Admin" message with persons email.
***********************************************************************************/

CREATE PROCEDURE dbo.stp_eEmailSender
(
    @EmailRequestID int
)

AS

SET NOCOUNT ON

-- Variable Declaration Section
DECLARE @vRecipients varchar(1024), @nCmd nvarchar(4000), @vParamList nvarchar(255), @vValue varchar(500),
	@intEmailTemplateID int, @intPersonsID int, @intPersonsCoverageID int, @intAppPersonRecordID int, 
	@intDependentsID int, @vTechSupportEmail varchar(255), @vTechSupportName varchar(255),
	@intEmployersID int, @intEEEmailTypeID int, @intEEEmailParametersID int, @vParamDesc varchar(50), 
	@vParamVariableName varchar(255), @vParamQuery varchar(4000), @vTableKey varchar(50),	
	@vAddccRecipients varchar(255), @vAddbccRecipients varchar(255), @v_ccRecipient varchar(255), 
	@v_bccRecipient varchar(255), @vFirstName varchar(50), @vLastName varchar(50), @vEmployersName varchar(50), 
	@vAddress varchar(50), @vAddress2 varchar(50), @vCity varchar(50), @vState varchar(10), @vZip varchar(10), 
	@vAdminEmailID varchar(50), @vAdminEmailName varchar(50), @intEmailTestFlag int, @intEmailTypeFlag int, 
	@vUniqueKey varchar(50), @vPersonsEmail varchar(50), @vPersonDayTimePhone varchar(50), 
	@vPersonName varchar(50), @vMsg varchar(7990), @vCustomText varchar(1000), @vSpUniqueKey varchar(100),	
	@intPersonAdminFlag tinyint, @intHasCustomMailFlag tinyint, -- 0 -- No custom email 1 -- custom email		
	@intProductsID int, @intOptionsID int, @intNYFlag tinyint, @vEmailText varchar(8000),
 	@intRecordPosition int, @intRecordCount int, @vRecipientName varchar(101), @vFromEmail varchar(255),
    	@vFromName varchar(255), @vSubject varchar(255), @intSendFlag int


DECLARE @tblEmailParameter Table(
	ParamDesc varchar(255), 
	ParamVariableName varchar(20), 
	ParamQuery varchar(1000), 
	TableKey varchar(50),
	ProcessOrder int identity(1,1))
-- End Variable Declaration Section

-- Variable Initilization Section
SET @intSendFlag = 0
SET @vEmailText = ''
SET @vTechSupportEmail = 'EnrlmntTechBA@unumprovident.com'
SET @vTechSupportName  = 'Enrollment Technology'
SET @intHasCustomMailFlag = 1	
SET @intRecordPosition = 1
-- End Variable Initilization Section

-- Retrieve the Email Request
SELECT	@intEmailTypeFlag = t.EmailTypeFlag
FROM	EmailRequests r 
    	INNER JOIN eeEmailTypes t ON r.eeEmailTypeID = t.eeEmailTypesID
WHERE	r.SentFlag = 0 
	AND r.EmailRequestID = @EmailRequestID 

-- EmailTypeID = 0 
If @intEmailTypeFlag = 0	--For Person
	BEGIN
		SELECT	@intEEEmailTypeID = r.eeEmailTypeID, 
			@intPersonsID = p.PersonsID,
			@intPersonsCoverageID = PersonsCoverageID,
			@intAppPersonRecordID = AppPersonRecordID, 
			@vRecipients = r.ToRecipient, 
			@v_ccRecipient = r.ccRecipient, 
			@v_bccRecipient = r.bccRecipient,
			@intEmployersID = e.EmployersID, 
			@vUniqueKey = e.UniqueKey, 
			@vFromEmail = e.FromEmailID,
			@vFromName = e.FromEmailName,
			@vAdminEmailID = l.AdminEmailID,
			@vAdminEmailName = l.AdminContactName,
			@intDependentsID = DependentsID,
			@intProductsID = ProductsID,
			@intOptionsID = OptionsID,
			@intNYFlag = NYFlag,
			@intEmailTestFlag = et.EmailTestFlag,
			@intEmailTemplateID = et.EmailTemplateID, 
               		@vSubject = et.Subject, 
               		@vAddccRecipients = et.ccRecipients, 
               		@vAddbccRecipients = et.bccRecipients,
    	    	 	@vFirstName = p.FirstName, 
                	@vLastName = p.LastName, 
                	@vAddress = p.Address, 
                	@vAddress2 = p.Address2, 
                	@vCity = p.City, 
                	@vState = p.State, 
                	@vZip = p.Zip, 
                	@vEmployersName = e.Name,
			@vPersonsEmail = p.Email
		FROM	EmailRequests r 
		        INNER JOIN eeEmailTypes t ON r.eeEmailTypeID = t.eeEmailTypesID
		        INNER JOIN Persons p ON r.PersonsID = p.PersonsID
		        INNER JOIN EmployersLocation l ON p.EmployersLocationID = l.EmployersLocationID
		        INNER JOIN Employers e ON l.EmployersID = e.EmployersID
			INNER JOIN EmailTemplates et ON e.EmployersID = et.EmployersID
				AND r.eeEmailTypeID = et.eeEmailTypesID
		WHERE	r.SentFlag = 0 
			AND r.EmailRequestID = @EmailRequestID 

        	-- check to see if we should even be sending it or not ...
		If @intEmailTestFlag IS Null
			BEGIN
				SET @intEmailTestFlag = 0
				SET @intHasCustomMailFlag = 0
			END	

	        If @intEmailTestFlag = 0 
	        	BEGIN
	            		SET @intSendFlag = 3
	       		END
	        Else -- Build the email
        		BEGIN
		            	If ( SELECT count(*) from EmailTemplateText WHERE EmailTemplateID = @intEmailTemplateID ) > 0
			    		SELECT	@vEmailText = EmailText 
		                	FROM 	EmailTemplateText
					WHERE 	EmailTemplateID = @intEmailTemplateID
			    	Else    -- use the generic template
					BEGIN
				    		SELECT	@vEmailText = EmailText 
			                	FROM 	eeEmailTemplateText
						WHERE 	eeEmailTypesID = @intEEEmailTypeID

						SET @intHasCustomMailFlag = 0
					END

		               	If CHARINDEX('@@', @vEmailText) > 0    
		              		BEGIN    -- NEED TO DO REPLACEMENT OF PARAMETERS
						If @intHasCustomMailFlag  = 1
				    			INSERT 	INTO @tblEmailParameter
			        			SELECT 	ep.ParamDesc, ep.ParamVariableName, ep.ParamQuery, ep.TableKey
							FROM 	EmailTemplateParameters p
		                        			INNER JOIN eeEmailParameters ep ON p.eeEmailParametersID = ep.eeEmailParametersID
		                			WHERE 	p.EmailTemplateID = @intEmailTemplateID
						Else
				    			INSERT 	INTO @tblEmailParameter
			        			SELECT 	ep.ParamDesc, ep.ParamVariableName, ep.ParamQuery, ep.TableKey
							FROM 	eeEmailTemplateParameters p
		                        			INNER JOIN eeEmailParameters ep ON p.eeEmailParametersID = ep.eeEmailParametersID
		                			WHERE 	p.eeEmailTypeID = @intEEEmailTypeID 
		
						SELECT @intRecordCount = count(*) FROM @tblEmailParameter
		
		                    		WHILE @intRecordPosition <= @intRecordCount
				    			BEGIN
								SELECT 	@vParamDesc = ParamDesc, 
									@vParamVariableName = ParamVariableName, 
									@vParamQuery = ParamQuery, 
									@vTableKey = TableKey
								FROM	@tblEmailParameter
								WHERE	ProcessOrder = @intRecordPosition
		
								SET @vValue = ''
		
			    					If ((@vTableKey = '@@PersonsID') AND (@intPersonsID = 0 OR @intPersonsID IS Null))
						   			OR ((@vTableKey = '@@PersonsCoverageID') AND (@intPersonsCoverageID = 0 OR @intPersonsCoverageID IS Null)) 
					   	   			OR ((@vTableKey = '@@AppPersonRecordID') AND (@intAppPersonRecordID = 0 OR @intAppPersonRecordID IS Null)) 
						   			OR ((@vTableKey = '@@EmployersID') AND (@intEmployersID = 0 OR @intEmployersID IS Null))       
						   			OR ((@vTableKey = '@@DependentsID') AND (@intDependentsID = 0 OR @intDependentsID IS Null))
			                        			BEGIN
						    				SELECT 'error getting var VALUES ', @vTableKey as 'TableKey'
						    				GOTO error_handler
									END
			
								-- Replace the @@ variable in the query with the correct value for that variable
					        		SET @nCmd = REPLACE(@vParamQuery, @vTableKey, (
			                            			SELECT CASE 
			                                			WHEN RTRIM(LTRIM(@vTableKey)) = '@@PersonsID' THEN CAST(@intPersonsID as varchar(10))
										WHEN RTRIM(LTRIM(@vTableKey)) = '@@PersonsCoverageID' THEN CAST(@intPersonsCoverageID as varchar(10))
										WHEN RTRIM(LTRIM(@vTableKey)) = '@@AppPersonRecordID' THEN CAST(@intAppPersonRecordID as varchar(10))
										WHEN RTRIM(LTRIM(@vTableKey)) = '@@EmployersID' THEN CAST(@intEmployersID as varchar(10))
				            					WHEN RTRIM(LTRIM(@vTableKey)) = '@@DependentsID' THEN CAST(@intDependentsID as varchar(10))
				            					WHEN RTRIM(LTRIM(@vTableKey)) = '@@ProductsID' THEN CAST(@intProductsID as varchar(10))
				            					WHEN RTRIM(LTRIM(@vTableKey)) = '@@OptionsID' THEN CAST(@intOptionsID as varchar(10))
							        	END))
			
								SET @nCmd = REPLACE(@nCmd, '@@PersonsID', CAST(@intPersonsID as varchar(10)))

								-- @vValue will catch the output of the query
								SET @vParamList = '@Value varchar(500) OUTPUT'
			
								-- New Email for Age Reduction and Age Band Cost replaces the table name
								If @intEEEmailTypeID IN (18,19) AND @vTableKey in ('@@ProductsID','@@OptionsID')
									SET @nCmd = REPLACE(@nCmd, '@TableName', (
										SELECT CASE 
											WHEN RTRIM(LTRIM(@vTableKey)) = '@@ProductsID' THEN 
												CASE LTRIM(@intNYFlag) 
													WHEN 0 THEN 'Products'  
													WHEN 1 THEN 'NextYearProducts'  
												END
										 	WHEN RTRIM(LTRIM(@vTableKey)) = '@@OptionsID' THEN 
												CASE LTRIM(@intNYFlag) 
													WHEN 0 THEN 'Options'  
													WHEN 1 THEN 'NextYearOptions'  
											END
										END))
			
			                        		EXEC sp_executesql @nCmd, @vParamList, @vValue OUTPUT
			
			    					If @@ERROR != 0
									GOTO error_handler
			
								if LTRIM(RTRIM(@vParamVariableName)) = '@@UniqueKey'
									SET @vSpUniqueKey = @vValue
			
			                        		-- Replace the @@ variable in the email text with the correct value
				                		SELECT @vEmailText = REPLACE (@vEmailText, RTRIM(LTRIM(@vParamVariableName)), IsNull(RTRIM(@vValue), ''))
			
								SET @intRecordPosition = @intRecordPosition + 1
				    			END --@intRecordPosition <= @intRecordCount
		
						If CHARINDEX('@@UniqueKey',@vEmailText) > 0 AND (@vSpUniqueKey = '' OR @vSpUniqueKey IS Null)
							BEGIN
								SELECT @vSpUniqueKey = UniqueKey FROM Employers WHERE EmployersID = @intEmployersID
							END
		
		                    		SELECT @vEmailText = REPLACE (@vEmailText, '@@UniqueKey', IsNull(RTRIM(@vSpUniqueKey), ''))
		
		    		    		-- There shouldn't be anymore @@'s in the EmailText, if there are, there's an error
				    		If CHARINDEX('@@', @vEmailText) > 0
		        	    			GOTO error_handler
		
		               		END    -- end of doing parameter replacements
		
		            	-- All Emails sent get this text added to the bottom!
				SET @vEmailText = @vEmailText + char(10) + char(10) + 'This message is for: ' +
					char(10)+ '  ' + @vFirstName + ' ' + @vLastName 
					/*+ char(10) + '  ' + @vAddress + char(10)
		
		            	If (@vAddress2 IS NOT Null) and (@vAddress2 != '')
		            		SET @vEmailText = @vEmailText + '  ' + @vAddress2 + char(10)
				*/
				SET @vEmailText = @vEmailText + --'  ' +  @vCity + ', ' + @vState + '  ' + @vZip +
					char(10) + '  ' + @vEmployersName
		
				-- If email is to be sent to tech support
		            	If @intEmailTestFlag = 1 
		            		BEGIN
			                	SET @vRecipients = @vTechSupportEmail
						SET @vRecipientName = @vTechSupportName
			                	SET @v_ccRecipient = null
			                	SET @v_bccRecipient = null
		
				        	SET @vMsg = char(10) + 'This email was intended for ' + RTRIM(@vFirstName) + ' ' + RTRIM(@vLastName) + 
			                              ', but the EmailTestFlag = 1.'
		    	    		END
			    	Else
			    		BEGIN
						If (@vRecipients = '') OR (@vRecipients IS Null)
							BEGIN
				                    		-- Getting Recipients
						    		SET @vRecipients = @vPersonsEmail
		
				                    		If (@vRecipients = '') OR (@vRecipients IS Null) OR (@vRecipients LIKE '% %')
				                    			BEGIN
					                        		If (@vAdminEmailID != '') AND (@vAdminEmailID IS NOT Null)
					                        			BEGIN
					                            				SET @vRecipients = @vAdminEmailID
												SET @vRecipientName = @vAdminEmailName
					                        			END
										Else
											BEGIN
												SELECT 	@vRecipients = FromEmailID, @vRecipientName = FromEmailName
												FROM	Employers
												WHERE	EmployersID = @intEmployersID
											END
					                        		SET @vMsg = char(10) + char(10) + 'This email has been sent to you because ' + RTRIM(@vFirstName) + ' ' + RTRIM(@vLastName) + 
					                                      	' does not have an email address in the system or the email address is invalid. Please follow up as appropriate.'
						    			END
				                    		Else
				                        		SET @vRecipientName = RTRIM(@vFirstName) + ' ' + RTRIM(@vLastName)
			                		END
			                	Else
			                    		SET @vRecipientName = RTRIM(@vFirstName) + ' ' + RTRIM(@vLastName)
		
			                	If (@vAddccRecipients != '') AND (@vAddccRecipients IS NOT Null)
					    		If (@v_ccRecipient != '') AND (@v_ccRecipient IS NOT Null)
								SET @v_ccRecipient = @v_ccRecipient + '; ' + @vAddccRecipients
				            		Else
								SET @v_ccRecipient = @vAddccRecipients
		
						If (@vAddbccRecipients != '') AND (@vAddbccRecipients IS NOT Null)
					    		If (@v_bccRecipient != '') and (@v_bccRecipient IS NOT Null)
					        		SET @v_bccRecipient = @v_bccRecipient + '; ' + @vAddbccRecipients
				            		Else
								SET @v_bccRecipient = @vAddbccRecipients
		
		            		END -- end of checking emailtestflag = 1 
		
		    	    	If @v_ccRecipient IS Null
		        		SET @v_ccRecipient = ''
		            	If @v_bccRecipient IS Null
					SET @v_bccRecipient = ''
		
			    	SET @vSubject = @vSubject + '      ' + IsNull(@vUniqueKey, '')
		
			    	If (@vRecipients = '') OR (@vRecipients IS Null) OR (@vRecipients LIKE '% %')
			    		BEGIN        -- this is to stop it from erring out
						SET @vRecipients = @vTechSupportEmail
			    	        	SET @vMsg = char(10) + char(10) + 'This email was intended for ' + RTRIM(@vFirstName) + ' ' + RTRIM(@vLastName) + 
			                              ', but they don''t have an email address, nor does an administrator.'
			    		END
		
		             	If @vMsg IS NOT Null
		                	SET @vEmailText = @vEmailText + @vMsg
		
		            	SET @intSendFlag = 1
			END -- Build the email
	END -- End EmailTypeFlag = 0
Else -- EmailTypeFlag  = 1 
    	BEGIN
		-- PersonAdminFlag 0 -- For Person and 1 -- Admin
	        SELECT 	@vCustomText        = c.PersonText, 
	            	@vPersonName        = c.PersonName, 
	            	@vPersonsEmail       = c.PersonEmailID, 
	            	@vPersonDayTimePhone= c.PersonDayTimePhone,
	            	@vSubject           = c.Subject,
	            	@vRecipients        = ToRecipient, 
	            	@v_ccRecipient       = ccRecipient, 
	            	@v_bccRecipient      = bccRecipient,
	            	@vFromEmail         = c.PersonEmailID,  -- Should always come from Person sending, whether EE or Admin feature
	            	@vFromName          = c.PersonName,     -- Should always come from Person sending, whether EE or Admin feature
	            	@vAdminEmailID      = 	CASE
	                                     		WHEN c.PersonAdminFlag = 0 THEN l.AdminEmailID
	                                     		ELSE g.AdminEmailID
	                                 	END,
	            	@vAdminEmailName    = 	CASE
	                                     		WHEN c.PersonAdminFlag = 0 THEN l.AdminContactName
	                                     		ELSE g.AdminEmailName
	                                	END
	        FROM 	EmailRequests r 
	                INNER JOIN EmailCustomMessage c         ON r.EmailRequestID        = c.EmailRequestID
	                LEFT OUTER JOIN Persons p               ON r.PersonsID             = p.PersonsID
	                LEFT OUTER JOIN EmployersLocation l     ON p.EmployersLocationID   = l.EmployersLocationID
	                LEFT OUTER JOIN Employers e             ON l.EmployersID           = e.EmployersID
	                LEFT OUTER JOIN Administration a        ON r.PersonsID             = a.AdministrationID
	                LEFT OUTER JOIN GroupEmployer g         ON g.GroupEmployerID       = a.GroupEmployerID
	        WHERE 	r.SentFlag        = 0
	            	AND r.EmailRequestID  = @EmailRequestID 
	
	        If (@vAdminEmailID != '') and (@vAdminEmailID IS NOT Null)
	        	BEGIN
				SET @vRecipients = @vAdminEmailID
				SET @vRecipientName = @vAdminEmailName
	
	         		SET @vEmailText = 'DO NOT REPLY DIRECTLY TO THIS EMAIL. BE SURE TO USE THE EMAIL ID SUPPLIED BELOW.' + char(10)
		        	SET @vEmailText = @vEmailText + 'From:  ' + @vPersonName
	        	    	SET @vEmailText = @vEmailText + '       ' + @v_ccRecipient
	            		SET @vEmailText = @vEmailText + '       ' + @vPersonDayTimePhone + char(10)
	            		SET @vEmailText = @vEmailText + @vCustomText
			
	                	If @intEmailTestFlag = 1
	        			BEGIN
	                	    		SET @vMsg = 'To: ' + @vRecipients + '  cc: ' + @v_ccRecipient + '  bcc: ' + @v_bccRecipient + char(10) + @vMsg
	            				SET @vRecipients = @vTechSupportEmail
						SET @v_ccRecipient = Null
						SET @v_bccRecipient = Null
						SET @vRecipientName = @vTechSupportName
				      	END
	
	        		If @vMsg IS NOT Null
	            			SET @vEmailText = @vEmailText + @vMsg
	        	    
				SET @intSendFlag = 1
	    		END 
		Else
			BEGIN
		        	SET @intSendFlag = 5
				GOTO error_handler
			END
	END -- End  EMAILTYPEFLAG  = 1 

SELECT 	@vFromEmail AS FromEmail,
    	@vFromName AS FromName, 
	@vSubject AS Subject, 
	@intSendFlag AS SendFlag,
	@vRecipients AS Recipient, 
	@vRecipientName AS RecipientName,
	@v_ccRecipient AS ccRecipient,
	@v_bccRecipient AS bccRecipient,
	@vEmailText AS EmailText

RETURN(0)


error_handler:
	If @intSendFlag = 0
    		SET @intSendFlag = 2 -- error occurred

    return -1


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO